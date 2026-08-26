locals {
  # Terraform has no "switch" statement. The idiom is a lookup map keyed by the
  # selector (here var.env) whose values are per-case configuration objects.
  env_settings = {
    dev = {
      bucket_count = 1
      billing_mode = "PAY_PER_REQUEST"
      versioning   = false
    }
    staging = {
      bucket_count = 2
      billing_mode = "PAY_PER_REQUEST"
      versioning   = true
    }
    prod = {
      bucket_count = 3
      billing_mode = "PROVISIONED"
      versioning   = true
    }
  }

  # lookup() with a default acts as the "switch ... default:" fallback case.
  selected = lookup(local.env_settings, var.env, local.env_settings["dev"])

  # A second map used as a value-to-value switch (env -> log retention days).
  retention_days = lookup(
    { dev = 7, staging = 30, prod = 365 },
    var.env,
    7,
  )

  common_tags = {
    env       = var.env
    owner     = "workshop"
    lab       = "lab9-switch-with-maps"
    retention = tostring(local.retention_days)
  }
}
