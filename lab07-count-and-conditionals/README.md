# Lab 7 — Count & Conditionals

| | |
|---|---|
| **Duration** | 30 minutes |
| **Difficulty** | Intermediate |
| **Format** | Guided Lab |
| **Module** | 7 · Terraform Language — Meta-Arguments |

## Overview

The earlier labs created a fixed set of resources. Real infrastructure is
rarely fixed: you want *N* buckets, or a resource that only exists in
production. This lab introduces the **`count`** meta-argument and Terraform's
**conditional (ternary) expressions**, the two building blocks for "how many"
and "whether at all".

Everything here **plans offline** — the provider sets
`skip_requesting_account_id = true` and every resource is create-only, so you
can `terraform plan` without LocalStack running.

## Learning Objectives
- Use `count` to create a variable number of near-identical resources
- Index instances with `count.index` and reference them as a list
- Conditionally create a resource with `count = condition ? 1 : 0`
- Drive optional child resources from a `bool` variable
- Read across counted resources with the `[*]` splat and `one()`
- Change tags dynamically with a ternary in `locals`

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | AWS provider aimed at LocalStack; `skip_requesting_account_id` enables offline plans |
| `variables.tf` | `bucket_count` (validated), `create_logging_bucket`, `enable_versioning`, `env`, `name_prefix` |
| `locals.tf` | `common_tags` whose `tier`/`retention` change via a ternary on `env` |
| `main.tf` | Counted data buckets, a conditional logging bucket, and bool-driven versioning |
| `outputs.tf` | Splat + `one()` outputs |
| `dev.tfvars` | Concrete values for the `dev` environment |

### The three patterns, explained
```hcl
# 1. count for N copies
resource "aws_s3_bucket" "data" {
  count  = var.bucket_count
  bucket = "${var.name_prefix}-${var.env}-data-${count.index + 1}"
}

# 2. conditional creation (0 or 1 instance)
resource "aws_s3_bucket" "logging" {
  count  = var.create_logging_bucket ? 1 : 0
  bucket = "${var.name_prefix}-${var.env}-logging"
}

# 3. ternary in locals
tier = local.is_prod ? "critical" : "standard"
```
Because a conditional resource is really "a list of 0 or 1", you read it with
`one(aws_s3_bucket.logging[*].bucket)` — which returns the single value or
`null`.

## Step 1 — Plan with the defaults (offline)

```bash
cd lab07-count-and-conditionals
terraform init
terraform plan -var-file=dev.tfvars
```

**Expected output (tail):**
```
Plan: 4 to add, 0 to change, 0 to destroy.
```
Three data buckets + one logging bucket = 4 (versioning is off by default).

## Step 2 — Flip the conditionals

```bash
# Drop the logging bucket -> 3 to add
terraform plan -var-file=dev.tfvars -var='create_logging_bucket=false'

# Turn on versioning and scale to 5 buckets -> 5 buckets + 5 versioning + 1 logging = 11
terraform plan -var-file=dev.tfvars -var='enable_versioning=true' -var='bucket_count=5'
```

## Step 3 — See the ternary switch on env

```bash
terraform plan -var-file=dev.tfvars -var='env=prod'
```
The `tier`/`retention` tags flip to `critical`/`long` for production.

## Step 4 — Apply against LocalStack (optional)

```bash
localstack start -d        # Community edition is enough (S3 only)
terraform apply -var-file=dev.tfvars -auto-approve
awslocal s3 ls             # list the created buckets
```

## Success Criteria
- [ ] Default `plan` shows `4 to add`
- [ ] `create_logging_bucket=false` shows `3 to add`
- [ ] `enable_versioning=true` adds one versioning resource per data bucket
- [ ] `env=prod` changes the `tier`/`retention` tag values

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `bucket_count must be between 1 and 10` | Validation block rejected the value | Pass `1 <= bucket_count <= 10` |
| `Error: Invalid index` on `aws_s3_bucket.logging[0]` | Referencing index 0 when the bucket is disabled | Use `one(...[*]...)` instead of `[0]` |
| Plan wants to recreate all buckets after removing one | `count` keys by index, so removing a middle item shifts the rest | Prefer `for_each` (see Lab 8) when identity matters |

## Cleanup
```bash
terraform destroy -var-file=dev.tfvars -auto-approve
```

## Next Steps
Lab 8 replaces index-based `count` with **`for_each`**, which keys resources by
a stable name so adding/removing one entry no longer disturbs the others.
