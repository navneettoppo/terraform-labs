variable "bucket_name" {
  type        = string
  description = "S3 bucket name"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,63}$", var.bucket_name))
    error_message = "Use 3-63 lowercase chars, digits, or hyphens."
  }
}

variable "env" {
  type        = string
  description = "Environment name (e.g. dev, staging, prod)"
  default     = "local"
}

variable "tags" {
  type    = map(string)
  default = { env = "local" }
}
