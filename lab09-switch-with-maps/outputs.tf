output "selected_settings" {
  description = "The env-specific settings chosen by the lookup switch"
  value       = local.selected
}

output "retention_days" {
  description = "Log retention resolved from the env switch"
  value       = local.retention_days
}

output "bucket_names" {
  description = "Buckets created for the selected environment"
  value       = aws_s3_bucket.this[*].bucket
}
