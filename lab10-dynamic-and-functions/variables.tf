variable "env" {
  type        = string
  description = "Environment name"
  default     = "dev"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for all resource names"
  default     = "ls-lab10"
}

# Each object becomes a dynamically-generated cors_rule block.
variable "cors_rules" {
  type = list(object({
    allowed_methods = list(string)
    allowed_origins = list(string)
    max_age_seconds = optional(number, 3000)
  }))
  description = "CORS rules rendered via a dynamic block"
  default = [
    {
      allowed_methods = ["GET", "HEAD"]
      allowed_origins = ["https://example.com"]
    },
    {
      allowed_methods = ["PUT", "POST"]
      allowed_origins = ["https://admin.example.com"]
      max_age_seconds = 600
    },
  ]
}

variable "extra_tags" {
  type        = map(string)
  description = "Additional tags merged over the defaults"
  default     = { cost_center = "1234" }
}
