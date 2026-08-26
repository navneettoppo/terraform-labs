# count: create N numbered data buckets.
resource "aws_s3_bucket" "data" {
  count  = var.bucket_count
  bucket = "${var.name_prefix}-${var.env}-data-${count.index + 1}"
  tags   = local.common_tags
}

# Conditional resource creation via count = condition ? 1 : 0.
resource "aws_s3_bucket" "logging" {
  count  = var.create_logging_bucket ? 1 : 0
  bucket = "${var.name_prefix}-${var.env}-logging"
  tags   = merge(local.common_tags, { purpose = "access-logs" })
}

# Conditional child resource driven by a bool, one per data bucket.
resource "aws_s3_bucket_versioning" "data" {
  count  = var.enable_versioning ? var.bucket_count : 0
  bucket = aws_s3_bucket.data[count.index].id

  versioning_configuration {
    status = "Enabled"
  }
}
