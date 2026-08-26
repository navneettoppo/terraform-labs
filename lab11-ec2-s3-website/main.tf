# Static website hosting: S3 bucket + HTML upload (modular).
module "website" {
  source      = "./modules/s3-website"
  bucket_name = local.site_bucket
  site_dir    = "${path.module}/site"
  tags        = local.common_tags
}

# Compute layer: EC2 instance that serves an HTML landing page linking to S3.
module "compute" {
  source        = "./modules/ec2-instance"
  name          = "${var.name_prefix}-${var.env}-web"
  ami_id        = var.ami_id
  instance_type = var.instance_type
  website_url   = module.website.website_endpoint
  tags          = local.common_tags
}
