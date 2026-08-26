variable "bucket_name" {
  type        = string
  description = "S3 bucket provisioned by the GitOps pipeline"
  default     = "ls-tf-gitops-006"
}

variable "table_name" {
  type        = string
  description = "DynamoDB table provisioned by the GitOps pipeline"
  default     = "ls-tf-gitops-006-table"
}

variable "env" {
  type        = string
  description = "Environment name, injected by the CI job"
  default     = "ci"
}
