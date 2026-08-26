env         = "dev"
name_prefix = "ls-lab8"

buckets = {
  raw       = { versioned = false, team = "ingest" }
  processed = { versioned = true, team = "analytics" }
  archive   = { versioned = true, team = "platform" }
}

table_names = ["events", "sessions", "audit"]
