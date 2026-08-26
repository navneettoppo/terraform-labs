resource "aws_s3_bucket" "demo" {
  bucket = "ls-tf-demo-005"

  tags = {
    env   = "local"
    owner = "workshop"
  }
}
