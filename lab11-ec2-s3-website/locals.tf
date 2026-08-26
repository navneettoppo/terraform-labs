locals {
  common_tags = {
    env   = var.env
    owner = "workshop"
    lab   = "lab11-ec2-s3-website"
  }

  site_bucket = "${var.name_prefix}-${var.env}-site"
}
