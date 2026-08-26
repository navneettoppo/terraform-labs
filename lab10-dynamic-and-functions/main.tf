resource "aws_s3_bucket" "assets" {
  bucket = local.bucket_name
  tags   = local.tags
}

# dynamic block: generate one cors_rule per element of var.cors_rules.
resource "aws_s3_bucket_cors_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id

  dynamic "cors_rule" {
    for_each = var.cors_rules
    content {
      allowed_methods = cors_rule.value.allowed_methods
      allowed_origins = cors_rule.value.allowed_origins
      max_age_seconds = cors_rule.value.max_age_seconds
    }
  }
}
