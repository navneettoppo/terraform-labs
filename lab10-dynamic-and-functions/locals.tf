locals {
  # Function showcase --------------------------------------------------------
  base_tags = {
    env   = lower(var.env)
    owner = "workshop"
    lab   = "lab10-dynamic-and-functions"
  }

  # merge() overlays user tags on top of the defaults.
  tags = merge(local.base_tags, var.extra_tags)

  # format()/join()/upper() build a human-readable summary string.
  methods_summary = join(
    " | ",
    [for r in var.cors_rules : upper(join(",", r.allowed_methods))]
  )

  # A normalized, DNS-safe bucket name via replace() + lower().
  bucket_name = lower(replace("${var.name_prefix}-${var.env}-assets", "_", "-"))

  # jsonencode() renders the rules as a JSON policy-like document.
  cors_document = jsonencode({
    rules = [for i, r in var.cors_rules : {
      id      = format("rule-%02d", i + 1)
      methods = r.allowed_methods
      origins = r.allowed_origins
    }]
  })
}
