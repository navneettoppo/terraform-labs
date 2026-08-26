locals {
  # Ternary conditional: production gets a hardened tag set.
  is_prod = var.env == "prod"

  common_tags = {
    env       = var.env
    owner     = "workshop"
    lab       = "lab7-count-and-conditionals"
    tier      = local.is_prod ? "critical" : "standard"
    retention = local.is_prod ? "long" : "short"
  }
}
