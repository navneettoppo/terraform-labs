# Number of buckets is selected by the env "switch".
resource "aws_s3_bucket" "this" {
  count  = local.selected.bucket_count
  bucket = "${var.name_prefix}-${var.env}-${count.index + 1}"
  tags   = local.common_tags
}

# Versioning toggled by the selected case.
resource "aws_s3_bucket_versioning" "this" {
  count  = local.selected.versioning ? local.selected.bucket_count : 0
  bucket = aws_s3_bucket.this[count.index].id

  versioning_configuration {
    status = "Enabled"
  }
}

# Billing mode is switched per env; PROVISIONED needs read/write capacity.
resource "aws_dynamodb_table" "this" {
  name         = "${var.name_prefix}-${var.env}-table"
  billing_mode = local.selected.billing_mode
  hash_key     = "id"

  read_capacity  = local.selected.billing_mode == "PROVISIONED" ? 5 : null
  write_capacity = local.selected.billing_mode == "PROVISIONED" ? 5 : null

  attribute {
    name = "id"
    type = "S"
  }

  tags = local.common_tags
}
