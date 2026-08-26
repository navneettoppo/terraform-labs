output "bucket_name" {
  description = "Name of the website bucket"
  value       = aws_s3_bucket.site.bucket
}

output "bucket_arn" {
  description = "ARN of the website bucket"
  value       = aws_s3_bucket.site.arn
}

output "website_endpoint" {
  description = "S3 static website hosting endpoint"
  value       = aws_s3_bucket_website_configuration.site.website_endpoint
}

output "uploaded_objects" {
  description = "HTML object keys uploaded to the bucket"
  value       = sort(keys(aws_s3_object.html))
}
