# for expression over a for_each resource map to build name => arn.
output "bucket_arns" {
  description = "Map of logical bucket name to its ARN"
  value       = { for name, b in aws_s3_bucket.this : name => b.arn }
}

output "versioned_bucket_names" {
  description = "Buckets that had versioning enabled"
  value       = keys(local.versioned_buckets)
}

output "table_names" {
  description = "Fully-qualified DynamoDB table names"
  value       = sort([for t in aws_dynamodb_table.this : t.name])
}

output "teams" {
  description = "Distinct, uppercased owning teams"
  value       = local.teams
}
