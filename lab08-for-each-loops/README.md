# Lab 8 — Loops with `for_each` and `for`

| | |
|---|---|
| **Duration** | 35 minutes |
| **Difficulty** | Intermediate |
| **Format** | Guided Lab |
| **Module** | 8 · Terraform Language — Iteration |

## Overview

Lab 7 used `count`, which keys resources by **position**. Removing the middle
item shifts every index after it, forcing needless changes. This lab uses
**`for_each`**, which keys resources by a **stable name**, and **`for`
expressions**, which transform and filter collections. Together they are the
idiomatic way to manage families of resources in Terraform.

Plans run **offline** (no LocalStack needed).

## Learning Objectives
- Iterate resources with `for_each` over a `map(object)` and a `set(string)`
- Reference `each.key` / `each.value` inside a resource
- Drive one resource off another's `for_each` keys
- Filter a collection with a `for` expression (`... if ...`)
- Transform collections with `for`, `distinct`, `keys`, `sort`
- Understand why `for_each` is safer than `count`

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | LocalStack provider with offline-plan flags |
| `variables.tf` | `buckets` (`map(object)`), `table_names` (`set(string)`), `env`, `name_prefix` |
| `locals.tf` | `versioned_buckets` (filtered map) and `teams` (transformed list) |
| `main.tf` | Buckets, versioning, and DynamoDB tables — all via `for_each` |
| `outputs.tf` | Maps/lists built with `for` expressions |
| `dev.tfvars` | Concrete bucket map and table set |

### `for_each` vs `count`
```hcl
# Keyed by name: aws_s3_bucket.this["archive"]
resource "aws_s3_bucket" "this" {
  for_each = var.buckets
  bucket   = "${var.name_prefix}-${var.env}-${each.key}"
  tags     = merge(local.common_tags, { team = each.value.team })
}
```
Remove `raw` from the map and only that bucket is destroyed — `processed` and
`archive` keep their identity. With `count`, removing an early element would
re-index (and disrupt) the rest.

### `for` expressions
```hcl
# filter a map
versioned_buckets = { for name, cfg in var.buckets : name => cfg if cfg.versioned }

# transform a list
teams = distinct([for cfg in var.buckets : upper(cfg.team)])
```

## Step 1 — Plan with the defaults (offline)

```bash
cd lab08-for-each-loops
terraform init
terraform plan -var-file=dev.tfvars
```

**Expected output (tail):**
```
Plan: 8 to add, 0 to change, 0 to destroy.
```
3 buckets + 2 versioning (only the `versioned` ones) + 3 tables = 8.

## Step 2 — Inspect the addressing

```bash
terraform plan -var-file=dev.tfvars | Select-String 'aws_s3_bucket.this'
```
Note the **named** addresses like `aws_s3_bucket.this["processed"]` instead of
`[0]`, `[1]`, `[2]`.

## Step 3 — Add a bucket, watch the diff

Add an entry to `buckets` in `dev.tfvars`:
```hcl
logs = { versioned = false, team = "ops" }
```
Then:
```bash
terraform plan -var-file=dev.tfvars
```
Only the **new** bucket is added — existing ones are untouched.

## Step 4 — Apply against LocalStack (optional)

```bash
localstack start -d        # Community edition (S3 + DynamoDB)
terraform apply -var-file=dev.tfvars -auto-approve
awslocal s3 ls
awslocal dynamodb list-tables
```

## Success Criteria
- [ ] Default `plan` shows `8 to add`
- [ ] Resource addresses are keyed by name, not index
- [ ] Adding one bucket adds exactly one resource
- [ ] `versioned_bucket_names` output lists only `processed` and `archive`

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `Invalid for_each argument ... set of strings` | Passing a list where a set is required | Wrap with `toset([...])` |
| `each.value` is an object, not a string | `for_each` over a `map(object)` | Access fields: `each.value.team` |
| Every resource recreated after edit | Accidentally switched between `count` and `for_each` | Keep the meta-argument stable; migrate with `terraform state mv` |

## Cleanup
```bash
terraform destroy -var-file=dev.tfvars -auto-approve
```

## Next Steps
Lab 9 uses maps for a different purpose — as a **`switch`/`case` replacement**,
selecting a whole configuration block by environment.
