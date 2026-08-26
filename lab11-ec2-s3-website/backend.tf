# Remote state stored in LocalStack S3, with DynamoDB for state locking.
#
# The state bucket and lock table MUST exist before `terraform init`.
# Create them once with scripts/bootstrap.sh (uses awslocal), then run init.
#
# Backend blocks cannot use variables, so these values are hard-coded to match
# the resources created by the bootstrap script.
terraform {
  backend "s3" {
    bucket         = "ls-tf-state"
    key            = "lab11/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "ls-tf-locks"

    access_key                  = "test"
    secret_key                  = "test"
    skip_credentials_validation = true
    skip_metadata_api_check     = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
    use_path_style              = true

    endpoints = {
      s3       = "http://localhost:4566"
      dynamodb = "http://localhost:4566"
    }
  }
}
