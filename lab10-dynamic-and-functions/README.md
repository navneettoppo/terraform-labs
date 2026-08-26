# Lab 10 — Dynamic Blocks & Built-in Functions

| | |
|---|---|
| **Duration** | 35 minutes |
| **Difficulty** | Intermediate |
| **Format** | Guided Lab |
| **Module** | 10 · Terraform Language — Generation & Functions |

## Overview

Some resources contain **repeatable nested blocks** (rules, ingress, settings).
Writing them by hand doesn't scale. This lab uses a **`dynamic` block** to
generate one nested block per element of a variable, and tours Terraform's
**built-in functions** for strings, collections, and encoding.

Plans run **offline** (no LocalStack needed).

## Learning Objectives
- Generate nested blocks with `dynamic "<block>" { for_each ... content { ... } }`
- Reference the iterator via `<block>.value` / `<block>.key`
- Use `optional()` object attributes with defaults
- Apply string functions: `lower`, `upper`, `replace`, `join`, `format`
- Apply collection/encoding functions: `merge`, `length`, `jsonencode`
- Build documents with a `for` expression inside `jsonencode`

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | LocalStack provider (S3 only) with offline-plan flags |
| `variables.tf` | `cors_rules` (`list(object)` with `optional()`), `extra_tags`, `env`, `name_prefix` |
| `locals.tf` | Function showcase: tags, summary string, normalized name, JSON doc |
| `main.tf` | S3 bucket + `aws_s3_bucket_cors_configuration` with a `dynamic` block |
| `outputs.tf` | Values produced by the functions |
| `dev.tfvars` | Two CORS rules + extra tags |

### The dynamic block
```hcl
dynamic "cors_rule" {
  for_each = var.cors_rules
  content {
    allowed_methods = cors_rule.value.allowed_methods
    allowed_origins = cors_rule.value.allowed_origins
    max_age_seconds = cors_rule.value.max_age_seconds
  }
}
```
One `cors_rule` block is emitted per element of `var.cors_rules`.

### `optional()` with a default
```hcl
variable "cors_rules" {
  type = list(object({
    allowed_methods = list(string)
    allowed_origins = list(string)
    max_age_seconds = optional(number, 3000)   # defaulted when omitted
  }))
}
```

## Step 1 — Plan with two rules (offline)

```bash
cd lab10-dynamic-and-functions
terraform init
terraform plan -var-file=dev.tfvars
```

**Expected output (tail):**
```
Plan: 2 to add, 0 to change, 0 to destroy.
```
One bucket + one CORS configuration (containing two generated `cors_rule`
blocks) = 2.

## Step 2 — Read the function outputs

```bash
terraform plan -var-file=dev.tfvars | Select-String 'methods_summary|cors_rule_count|bucket_name'
```
Watch `bucket_name` get normalized (lowercased, `_`→`-`) and `methods_summary`
built with `join`/`upper`.

## Step 3 — Change the rule count

Add a third rule to `cors_rules` in `dev.tfvars`, then re-plan:
```bash
terraform plan -var-file=dev.tfvars
```
`cors_rule_count` becomes `3` and a third nested block is generated — no
resource changes to the block wiring itself.

## Step 4 — Apply against LocalStack (optional)

```bash
localstack start -d        # Community edition (S3)
terraform apply -var-file=dev.tfvars -auto-approve
awslocal s3api get-bucket-cors --bucket ls-lab10-dev-assets
```

## Success Criteria
- [ ] Default `plan` shows `2 to add`
- [ ] The CORS configuration contains one block per `cors_rules` entry
- [ ] A rule omitting `max_age_seconds` defaults to `3000`
- [ ] `bucket_name` output is lowercased and hyphenated
- [ ] `cors_document` output is valid JSON

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `Unsupported block type "dynamic"` inside `content` | Nesting `dynamic` incorrectly | `content { ... }` holds real block args, not another `dynamic` unless intended |
| `optional` attribute missing default | `optional(number)` without a default returns `null` | Use `optional(number, 3000)` to supply one |
| `jsonencode` output shows `\"` escaping in console | Terraform quotes the string for display | The stored value is valid JSON; verify with `terraform output -raw cors_document` |

## Cleanup
```bash
terraform destroy -var-file=dev.tfvars -auto-approve
```

## Next Steps
Lab 11 brings it all together: **modules**, **EC2 + S3**, static-website
hosting, and **remote state** stored in LocalStack S3 with DynamoDB locking.
