variable "project_id" {
  description = "Explicit project for the state bucket."
  type        = string
  nullable    = false
}

variable "state_bucket_name" {
  description = "Globally unique bucket name; choose privately."
  type        = string
  nullable    = false
}

variable "location" {
  description = "State storage location; confirm residency requirements."
  type        = string
  default     = "EU"
  nullable    = false
}
