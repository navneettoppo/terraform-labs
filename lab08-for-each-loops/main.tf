# for_each over a map(object): each.key is the logical name, each.value the config.
resource "aws_s3_bucket" "this" {
  for_each = var.buckets
  bucket   = "${var.name_prefix}-${var.env}-${each.key}"
  tags     = merge(local.common_tags, { team = each.value.team })
}

# for_each driven by a filtered local map (only versioned buckets get this).
resource "aws_s3_bucket_versioning" "this" {
  for_each = local.versioned_buckets
  bucket   = aws_s3_bucket.this[each.key].id

  versioning_configuration {
    status = "Enabled"
  }
}

# for_each over a set(string).
resource "aws_dynamodb_table" "this" {
  for_each     = var.table_names
  name         = "${var.name_prefix}-${var.env}-${each.value}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = local.common_tags
}
