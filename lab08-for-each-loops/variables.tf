variable "env" {
  type        = string
  description = "Environment name"
  default     = "dev"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for all resource names"
  default     = "ls-lab8"
}

# for_each over a map(object): each bucket carries its own settings.
variable "buckets" {
  type = map(object({
    versioned = bool
    team      = string
  }))
  description = "Map of logical bucket name => configuration"
  default = {
    raw       = { versioned = false, team = "ingest" }
    processed = { versioned = true, team = "analytics" }
    archive   = { versioned = true, team = "platform" }
  }
}

# for_each over a set(string): simple list of table names.
variable "table_names" {
  type        = set(string)
  description = "DynamoDB tables to create, one per name"
  default     = ["events", "sessions", "audit"]
}
