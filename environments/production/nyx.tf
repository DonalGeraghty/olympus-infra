variable "nyx" {
  description = "Private runtime settings for the existing Nyx service. Null keeps adoption disabled."
  type = object({
    image                  = string
    service_account        = string
    ingress                = string
    launch_stage           = string
    description            = string
    execution_environment  = string
    session_affinity       = bool
    timeout                = string
    concurrency            = number
    service_min_instances  = number
    service_max_instances  = number
    revision_min_instances = number
    revision_max_instances = number
    port                   = number
    port_name              = string
    cpu                    = string
    memory                 = string
    cpu_idle               = bool
    startup_cpu_boost      = bool
    startup_probe = object({
      initial_delay_seconds = number
      timeout_seconds       = number
      period_seconds        = number
      failure_threshold     = number
      port                  = number
      path                  = string
    })
    liveness_probe = object({
      initial_delay_seconds = number
      timeout_seconds       = number
      period_seconds        = number
      failure_threshold     = number
      port                  = number
      path                  = string
    })
  })
  default = null
}

resource "google_cloud_run_v2_service" "nyx" {
  count = var.nyx == null ? 0 : 1

  project             = var.project_id
  location            = var.region
  name                = "nyx"
  description         = var.nyx.description
  ingress             = var.nyx.ingress
  launch_stage        = var.nyx.launch_stage
  deletion_protection = true

  scaling {
    min_instance_count = var.nyx.service_min_instances
    max_instance_count = var.nyx.service_max_instances
  }

  template {
    service_account                  = var.nyx.service_account
    execution_environment            = var.nyx.execution_environment
    max_instance_request_concurrency = var.nyx.concurrency
    session_affinity                 = var.nyx.session_affinity
    timeout                          = var.nyx.timeout

    scaling {
      min_instance_count = var.nyx.revision_min_instances
      max_instance_count = var.nyx.revision_max_instances
    }

    containers {
      image = var.nyx.image

      ports {
        container_port = var.nyx.port
        name           = var.nyx.port_name
      }

      resources {
        limits = {
          cpu    = var.nyx.cpu
          memory = var.nyx.memory
        }
        cpu_idle          = var.nyx.cpu_idle
        startup_cpu_boost = var.nyx.startup_cpu_boost
      }

      startup_probe {
        initial_delay_seconds = var.nyx.startup_probe.initial_delay_seconds
        timeout_seconds       = var.nyx.startup_probe.timeout_seconds
        period_seconds        = var.nyx.startup_probe.period_seconds
        failure_threshold     = var.nyx.startup_probe.failure_threshold
        http_get {
          path = var.nyx.startup_probe.path
          port = var.nyx.startup_probe.port
        }
      }

      liveness_probe {
        initial_delay_seconds = var.nyx.liveness_probe.initial_delay_seconds
        timeout_seconds       = var.nyx.liveness_probe.timeout_seconds
        period_seconds        = var.nyx.liveness_probe.period_seconds
        failure_threshold     = var.nyx.liveness_probe.failure_threshold
        http_get {
          path = var.nyx.liveness_probe.path
          port = var.nyx.liveness_probe.port
        }
      }
    }
  }

  traffic {
    type    = "TRAFFIC_TARGET_ALLOCATION_TYPE_LATEST"
    percent = 100
  }

  lifecycle {
    prevent_destroy = true
    # Release tooling owns image selection and carries build metadata.
    ignore_changes = [template[0].containers[0].image, build_config, client, client_version]
  }
}
