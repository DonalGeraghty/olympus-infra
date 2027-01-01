variable "janus" {
  description = "Private runtime settings for the existing Janus service. Null keeps adoption disabled. Env values must be non-secret."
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
    condition = var.janus == null ? true : (
      length(distinct([for env in var.janus.environment : env.name])) == length(var.janus.environment) &&
      anytrue([for env in var.janus.environment : env.name == "JWT_SECRET_KEY" && env.secret_ref != null]) &&
      alltrue([
        for env in var.janus.environment : env.secret_ref != null
        ? env.value == null
        : env.value != null && (
          contains([
            "AI_KMS_KEY_NAME", "ANTHROPIC_MODEL", "FINANCE_SHEETS_SERVICE_ACCOUNT",
            "FLASK_ENV", "GOOGLE_CLOUD_PROJECT", "JANUS_ENV", "MISTRAL_MODEL",
            "OPENAI_MODEL", "VAPID_PUBLIC_KEY", "VAPID_SUBJECT",
          ], env.name) ||
          (contains(["PUSH_CRON_SECRET", "VAPID_PRIVATE_KEY"], env.name) && env.value == "")
        )
      ])
    )
    error_message = "Use unique names and a Secret Manager reference for the signing key. Literal values are limited to documented non-secret settings and empty optional credentials."
  }
}

resource "google_cloud_run_v2_service" "janus" {
  count = var.janus == null ? 0 : 1

  project             = var.project_id
  location            = var.region
  name                = "janus-api"
  description         = var.janus.description
  ingress             = var.janus.ingress
  launch_stage        = var.janus.launch_stage
  deletion_protection = true

  scaling {
    max_instance_count = var.janus.service_max_instances
  }

  template {
    service_account                  = var.janus.service_account
    execution_environment            = var.janus.execution_environment
    max_instance_request_concurrency = var.janus.concurrency
    session_affinity                 = var.janus.session_affinity
    timeout                          = var.janus.timeout

    scaling {
      max_instance_count = var.janus.revision_max_instances
    }

    containers {
      image = var.janus.image

      ports {
        container_port = var.janus.port
        name           = var.janus.port_name
      }

      resources {
        limits = {
          cpu    = var.janus.cpu
          memory = var.janus.memory
        }
        cpu_idle          = var.janus.cpu_idle
        startup_cpu_boost = var.janus.startup_cpu_boost
      }

      dynamic "env" {
        for_each = var.janus.environment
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
        initial_delay_seconds = var.janus.startup_probe.initial_delay_seconds
        timeout_seconds       = var.janus.startup_probe.timeout_seconds
        period_seconds        = var.janus.startup_probe.period_seconds
        failure_threshold     = var.janus.startup_probe.failure_threshold
        tcp_socket {
          port = var.janus.startup_probe.port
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
