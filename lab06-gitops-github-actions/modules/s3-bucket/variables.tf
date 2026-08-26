variable "bucket_name" {
  type        = string
  description = "Bucket name"
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the bucket"
  default     = {}
}
