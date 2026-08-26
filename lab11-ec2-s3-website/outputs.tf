output "website_endpoint" {
  description = "S3 static website endpoint (open in a browser via LocalStack)"
  value       = module.website.website_endpoint
}

output "website_bucket" {
  description = "Name of the S3 website bucket"
  value       = module.website.bucket_name
}

output "uploaded_pages" {
  description = "HTML pages uploaded to S3"
  value       = module.website.uploaded_objects
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = module.compute.instance_id
}

output "instance_private_ip" {
  description = "EC2 instance private IP"
  value       = module.compute.private_ip
}
