variable "env" {
  type        = string
  description = "Environment name (e.g. dev, staging, prod)"
  default     = "dev"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for all resource names"
  default     = "ls-lab7"
}

variable "bucket_count" {
  type        = number
  description = "How many numbered data buckets to create"
  default     = 3

  validation {
    condition     = var.bucket_count >= 1 && var.bucket_count <= 10
    error_message = "bucket_count must be between 1 and 10."
  }
}

variable "create_logging_bucket" {
  type        = bool
  description = "Conditionally create a dedicated logging bucket"
  default     = true
}

variable "enable_versioning" {
  type        = bool
  description = "Toggle S3 versioning on the data buckets"
  default     = false
}
