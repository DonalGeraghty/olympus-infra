variable "janus" {
  description = "Private runtime settings for the existing Janus service. Null keeps adoption disabled. Env values must be non-secret."
  type = object({
    image           = string
    service_account = string
    description     = string
    environment = list(object({
      name  = string
      value = optional(string)
      secret_ref = optional(object({
        secret  = string
        version = string
      }))
    }))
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

locals {
  janus_public_environment = {
    ANTHROPIC_MODEL = "claude-sonnet-5"
    FLASK_ENV       = "production"
    JANUS_ENV       = "production"
    MISTRAL_MODEL   = "mistral-small-2603"
    OPENAI_MODEL    = "gpt-5.6-sol"
  }
}

resource "google_cloud_run_v2_service" "janus" {
  count = var.janus == null ? 0 : 1

  project             = var.project_id
  location            = var.region
  name                = "janus-api"
  description         = var.janus.description
  ingress             = "INGRESS_TRAFFIC_ALL"
  launch_stage        = "GA"
  deletion_protection = true

  scaling {
    max_instance_count = 20
  }

  template {
    service_account                  = var.janus.service_account
    execution_environment            = ""
    max_instance_request_concurrency = 80
    session_affinity                 = false
    timeout                          = "300s"

    scaling {
      max_instance_count = 10
    }

    containers {
      image = var.janus.image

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

      dynamic "env" {
        for_each = merge(
          { for env in var.janus.environment : env.name => env if !contains(keys(local.janus_public_environment), env.name) },
          { for name, value in local.janus_public_environment : name => { name = name, value = value, secret_ref = null } },
        )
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
        initial_delay_seconds = 0
        timeout_seconds       = 240
        period_seconds        = 240
        failure_threshold     = 1
        tcp_socket {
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
