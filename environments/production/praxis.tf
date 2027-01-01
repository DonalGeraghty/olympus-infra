variable "praxis" {
  description = "Private runtime settings for the existing Praxis service. Null keeps adoption disabled. Env values must be non-secret."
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
    service_max_instances  = number
    revision_max_instances = number
    port                   = number
    port_name              = string
    cpu                    = string
    memory                 = string
    cpu_idle               = bool
    startup_cpu_boost      = bool
    environment = list(object({
      name  = string
      value = optional(string)
      secret_ref = optional(object({
        secret  = string
        version = string
      }))
    }))
    startup_probe = object({
      initial_delay_seconds = number
      timeout_seconds       = number
      period_seconds        = number
      failure_threshold     = number
      port                  = number
    })
  })
  default = null

  validation {
    condition = var.praxis == null ? true : (
      length(distinct([for env in var.praxis.environment : env.name])) == length(var.praxis.environment) &&
      alltrue([
        for env in var.praxis.environment : env.secret_ref == null
        ? env.value != null && contains([
          "JANUS_API_URL", "PRAXIS_AUTH_MODE", "PRAXIS_OAUTH_ISSUER",
          "PRAXIS_OAUTH_RESOURCE", "PRAXIS_OAUTH_SUBJECT", "PRAXIS_OAUTH_CLIENT_ID",
        ], env.name)
        : env.value == null
      ])
    )
    error_message = "Use unique names and Secret Manager references for credentials. Literal values are limited to documented Praxis settings."
  }
}

resource "google_cloud_run_v2_service" "praxis" {
  count = var.praxis == null ? 0 : 1

  project             = var.project_id
  location            = var.region
  name                = "praxis-mcp"
  description         = var.praxis.description
  ingress             = var.praxis.ingress
  launch_stage        = var.praxis.launch_stage
  deletion_protection = true

  scaling {
    max_instance_count = var.praxis.service_max_instances
  }

  template {
    service_account                  = var.praxis.service_account
    execution_environment            = var.praxis.execution_environment
    max_instance_request_concurrency = var.praxis.concurrency
    session_affinity                 = var.praxis.session_affinity
    timeout                          = var.praxis.timeout

    scaling {
      max_instance_count = var.praxis.revision_max_instances
    }

    containers {
      image = var.praxis.image

      ports {
        container_port = var.praxis.port
        name           = var.praxis.port_name
      }

      resources {
        limits = {
          cpu    = var.praxis.cpu
          memory = var.praxis.memory
        }
        cpu_idle          = var.praxis.cpu_idle
        startup_cpu_boost = var.praxis.startup_cpu_boost
      }

      dynamic "env" {
        for_each = var.praxis.environment
        content {
          name  = env.value.name
          value = env.value.value
          dynamic "value_source" {
            for_each = env.value.secret_ref[*]
            content {
              secret_key_ref {
                secret  = value_source.value.secret
                version = value_source.value.version
              }
            }
          }
        }
      }

      startup_probe {
        initial_delay_seconds = var.praxis.startup_probe.initial_delay_seconds
        timeout_seconds       = var.praxis.startup_probe.timeout_seconds
        period_seconds        = var.praxis.startup_probe.period_seconds
        failure_threshold     = var.praxis.startup_probe.failure_threshold
        tcp_socket {
          port = var.praxis.startup_probe.port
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
