variable "nyx" {
  description = "Private runtime settings for the existing Nyx service. Null keeps adoption disabled."
  type = object({
    image           = string
    service_account = string
    description     = string
  })
  default = null
}

resource "google_cloud_run_v2_service" "nyx" {
  count = var.nyx == null ? 0 : 1

  project             = var.project_id
  location            = var.region
  name                = "nyx"
  description         = var.nyx.description
  ingress             = "INGRESS_TRAFFIC_ALL"
  launch_stage        = "GA"
  deletion_protection = true

  scaling {
    min_instance_count = 0
    max_instance_count = 20
  }

  template {
    service_account                  = var.nyx.service_account
    execution_environment            = ""
    max_instance_request_concurrency = 80
    session_affinity                 = false
    timeout                          = "300s"

    scaling {
      min_instance_count = 0
      max_instance_count = 10
    }

    containers {
      image = var.nyx.image

      ports {
        container_port = 8080
        name           = "http1"
      }

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
        cpu_idle          = true
        startup_cpu_boost = true
      }

      startup_probe {
        initial_delay_seconds = 0
        timeout_seconds       = 2
        period_seconds        = 5
        failure_threshold     = 12
        http_get {
          path = "/health"
          port = 8080
        }
      }

      liveness_probe {
        initial_delay_seconds = 5
        timeout_seconds       = 2
        period_seconds        = 30
        failure_threshold     = 3
        http_get {
          path = "/health"
          port = 8080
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
