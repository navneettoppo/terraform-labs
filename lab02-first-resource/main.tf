resource "aws_s3_bucket" "demo" {
  bucket = "ls-tf-demo-001"

  tags = {
    env   = "local"
    owner = "workshop"
  }
}
