locals {
  common_tags = {
    env   = var.env
    owner = "workshop"
    lab   = "lab8-for-each-loops"
  }

  # for expression: filter the map down to only versioned buckets.
  versioned_buckets = {
    for name, cfg in var.buckets : name => cfg if cfg.versioned
  }

  # for expression building a list: uppercased team names, de-duplicated.
  teams = distinct([for cfg in var.buckets : upper(cfg.team)])
}
