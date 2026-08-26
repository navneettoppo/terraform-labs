variable "bucket_name" {
  type        = string
  description = "S3 bucket used as the event source"
  default     = "ls-tf-demo-004"
}

variable "queue_name" {
  type        = string
  description = "SQS queue name"
  default     = "ls-tf-demo-queue"
}

variable "function_name" {
  type        = string
  description = "Lambda function name"
  default     = "ls-tf-demo-fn"
}
