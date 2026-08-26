output "bucket_name" {
  description = "Normalized bucket name produced with string functions"
  value       = local.bucket_name
}

output "merged_tags" {
  description = "Tags after merge() of defaults and extra_tags"
  value       = local.tags
}

output "methods_summary" {
  description = "Summary string built with join()/upper()"
  value       = local.methods_summary
}

output "cors_rule_count" {
  description = "Number of dynamically-generated CORS rules"
  value       = length(var.cors_rules)
}

output "cors_document" {
  description = "JSON document produced with jsonencode()"
  value       = local.cors_document
}
