locals {
  common_tags = {
    env       = var.env
    owner     = "workshop"
    managedby = "github-actions"
  }
}

module "bucket" {
  source      = "./modules/s3-bucket"
  bucket_name = var.bucket_name
  tags        = local.common_tags
}

module "table" {
  source     = "./modules/dynamodb-table"
  table_name = var.table_name
  hash_key   = "id"
  tags       = local.common_tags
}
