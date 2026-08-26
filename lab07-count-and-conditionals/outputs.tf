# Splat expression collects an attribute across all count instances.
output "data_bucket_names" {
  description = "Names of every numbered data bucket"
  value       = aws_s3_bucket.data[*].bucket
}

# one() safely converts the 0-or-1 element list into a single value or null.
output "logging_bucket_name" {
  description = "Logging bucket name, or null when disabled"
  value       = one(aws_s3_bucket.logging[*].bucket)
}

output "versioning_enabled" {
  description = "Whether versioning was applied to the data buckets"
  value       = var.enable_versioning
}
