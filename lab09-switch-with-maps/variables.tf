variable "env" {
  type        = string
  description = "Environment to select settings for"
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.env)
    error_message = "env must be one of: dev, staging, prod."
  }
}

variable "name_prefix" {
  type        = string
  description = "Prefix for all resource names"
  default     = "ls-lab9"
}
