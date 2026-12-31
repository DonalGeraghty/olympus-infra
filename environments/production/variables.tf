variable "project_id" {
  description = "Explicit target Google Cloud project ID."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "Supply a valid Google Cloud project ID."
  }
}

variable "region" {
  description = "Default region for existing application resources."
  type        = string
  default     = "europe-west1"
  nullable    = false
}

variable "repositories" {
  description = "Opt-in standard Docker repositories; match all existing settings before import."
  type = map(object({
    location       = string
    description    = optional(string, "")
    immutable_tags = bool
    kms_key_name   = optional(string)
    labels         = optional(map(string), {})
  }))
  default  = {}
  nullable = false
}

variable "service_accounts" {
  description = "Opt-in user-managed service accounts only; no role bindings or keys."
  type = map(object({
    display_name = optional(string, "")
    description  = optional(string, "")
    disabled     = optional(bool, false)
  }))
  default  = {}
  nullable = false
}

variable "access" {
  description = "Explicitly verified existing API and additive IAM grants. All collections default empty."
  type = object({
    enabled_apis = optional(set(string), [])
    project_roles = optional(map(object({
      role   = string
      member = string
    })), {})
    service_account_roles = optional(map(object({
      account_id = string
      role       = string
      member     = string
    })), {})
    registry_roles = optional(map(object({
      location   = string
      repository = string
      role       = string
      member     = string
    })), {})
    run_roles = optional(map(object({
      location = string
      name     = string
      role     = string
      member   = string
    })), {})
    kms_roles = optional(map(object({
      crypto_key_id = string
      role          = string
      member        = string
    })), {})
    secret_roles = optional(map(object({
      secret_id = string
      role      = string
      member    = string
    })), {})
  })
  default  = {}
  nullable = false

  validation {
    condition = alltrue(flatten([
      [for grant in values(var.access.project_roles) : !contains(["roles/owner", "roles/editor"], grant.role) && !contains(["allUsers", "allAuthenticatedUsers"], grant.member)],
      [for grant in values(var.access.service_account_roles) : !contains(["roles/owner", "roles/editor"], grant.role) && !contains(["allUsers", "allAuthenticatedUsers"], grant.member)],
      [for grant in values(var.access.registry_roles) : !contains(["roles/owner", "roles/editor"], grant.role) && !contains(["allUsers", "allAuthenticatedUsers"], grant.member)],
      [for grant in values(var.access.run_roles) : !contains(["roles/owner", "roles/editor"], grant.role) && !contains(["allUsers", "allAuthenticatedUsers"], grant.member)],
      [for grant in values(var.access.kms_roles) : !contains(["roles/owner", "roles/editor"], grant.role) && !contains(["allUsers", "allAuthenticatedUsers"], grant.member)],
      [for grant in values(var.access.secret_roles) : !contains(["roles/owner", "roles/editor"], grant.role) && !contains(["allUsers", "allAuthenticatedUsers"], grant.member)],
    ]))
    error_message = "Broad owner/editor and public member grants are excluded from this adoption module."
  }
}
