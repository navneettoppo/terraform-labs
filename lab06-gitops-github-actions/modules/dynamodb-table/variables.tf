variable "table_name" {
  type        = string
  description = "DynamoDB table name"
}

variable "hash_key" {
  type        = string
  description = "Partition key attribute name"
  default     = "id"
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the table"
  default     = {}
}
