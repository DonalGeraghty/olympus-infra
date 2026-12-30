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
