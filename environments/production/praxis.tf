variable "praxis" {
  description = "Private runtime settings for the existing Praxis service. Null keeps adoption disabled. Env values must be non-secret."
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

locals {
  praxis_public_environment = {
    PRAXIS_AUTH_MODE = "oauth"
  }
}

resource "google_cloud_run_v2_service" "praxis" {
  count = var.praxis == null ? 0 : 1

  project             = var.project_id
  location            = var.region
  name                = "praxis-mcp"
  description         = var.praxis.description
  ingress             = "INGRESS_TRAFFIC_ALL"
  launch_stage        = "GA"
  deletion_protection = true

  scaling {
    max_instance_count = 20
  }

  template {
    service_account                  = var.praxis.service_account
    execution_environment            = ""
    max_instance_request_concurrency = 80
    session_affinity                 = false
    timeout                          = "300s"

    scaling {
      max_instance_count = 2
    }

    containers {
      image = var.praxis.image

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
          { for env in var.praxis.environment : env.name => env if !contains(keys(local.praxis_public_environment), env.name) },
          { for name, value in local.praxis_public_environment : name => { name = name, value = value, secret_ref = null } },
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
