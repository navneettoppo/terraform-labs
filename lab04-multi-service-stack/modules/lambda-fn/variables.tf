variable "function_name" {
  type        = string
  description = "Lambda function name"
}

variable "handler_zip" {
  type        = string
  description = "Path to the packaged Lambda deployment zip"
}

variable "sqs_arn" {
  type        = string
  description = "ARN of the SQS queue that will trigger this function"
}
