output "bucket_name" {
  value = module.bucket.name
}

output "bucket_arn" {
  value = module.bucket.arn
}

output "queue_url" {
  value = module.queue.url
}

output "queue_arn" {
  value = module.queue.arn
}

output "lambda_arn" {
  value = module.lambda.arn
}
