env         = "dev"
name_prefix = "ls-lab10"

cors_rules = [
  {
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["https://example.com"]
  },
  {
    allowed_methods = ["PUT", "POST"]
    allowed_origins = ["https://admin.example.com"]
    max_age_seconds = 600
  },
]

extra_tags = {
  cost_center = "1234"
  team        = "web"
}
