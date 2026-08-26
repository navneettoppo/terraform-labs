variable "bucket_name" {
  type        = string
  description = "Name of the S3 bucket that will host the static website"
}

variable "index_document" {
  type        = string
  description = "Index document served at the site root"
  default     = "index.html"
}

variable "error_document" {
  type        = string
  description = "Document served on 4xx errors"
  default     = "error.html"
}

variable "site_dir" {
  type        = string
  description = "Local directory containing the HTML files to upload"
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the bucket"
  default     = {}
}
