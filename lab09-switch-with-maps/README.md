# Lab 9 — "Switch" with lookup maps

| | |
|---|---|
| **Duration** | 30 minutes |
| **Difficulty** | Intermediate |
| **Format** | Guided Lab |
| **Module** | 9 · Terraform Language — Selection Patterns |

## Overview

Many languages have a `switch`/`case` statement to pick a branch based on a
value. **Terraform has no `switch`.** The idiomatic replacement is a **map keyed
by the selector**, resolved with `lookup(map, key, default)`. This lab uses that
pattern to select a whole per-environment configuration (bucket count, billing
mode, versioning) from a single `var.env`.

Plans run **offline** (no LocalStack needed).

## Learning Objectives
- Model a `switch` as a map of `case => configuration`
- Resolve a case with `lookup(map, key, default)` (the `default:` branch)
- Restrict the selector to valid cases with a `contains()` validation
- Drive resource arguments (count, capacity, versioning) from the selected case
- Omit an argument conditionally by setting it to `null`

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | LocalStack provider with offline-plan flags |
| `variables.tf` | `env` (validated to dev/staging/prod), `name_prefix` |
| `locals.tf` | `env_settings` map, `selected` (the resolved case), `retention_days` |
| `main.tf` | Buckets, versioning, and a DynamoDB table sized by the selected case |
| `outputs.tf` | The selected settings and resulting resources |
| `dev.tfvars` | Selects the `dev` case |

### The switch pattern
```hcl
env_settings = {
  dev     = { bucket_count = 1, billing_mode = "PAY_PER_REQUEST", versioning = false }
  staging = { bucket_count = 2, billing_mode = "PAY_PER_REQUEST", versioning = true  }
  prod    = { bucket_count = 3, billing_mode = "PROVISIONED",     versioning = true  }
}

# lookup(..., default) == "switch ... default:"
selected = lookup(local.env_settings, var.env, local.env_settings["dev"])
```
Conditional attribute omission:
```hcl
read_capacity  = local.selected.billing_mode == "PROVISIONED" ? 5 : null
```
Setting an argument to `null` tells Terraform to omit it entirely.

## Step 1 — Plan the `dev` case (offline)

```bash
cd lab09-switch-with-maps
terraform init
terraform plan -var-file=dev.tfvars
```

**Expected output (tail):**
```
Plan: 2 to add, 0 to change, 0 to destroy.
```
1 bucket + 1 DynamoDB table (versioning off, PAY_PER_REQUEST) = 2.

## Step 2 — Switch to the `prod` case

```bash
terraform plan -var-file=dev.tfvars -var='env=prod'
```
Now you get **3 buckets + 3 versioning + 1 table** (PROVISIONED, with
`read_capacity`/`write_capacity = 5`).

## Step 3 — Exercise the default/validation

```bash
# Rejected by the contains() validation:
terraform plan -var-file=dev.tfvars -var='env=qa'
```
You should see the custom error: `env must be one of: dev, staging, prod.`

## Step 4 — Apply against LocalStack (optional)

```bash
localstack start -d        # Community edition (S3 + DynamoDB)
terraform apply -var-file=dev.tfvars -var='env=prod' -auto-approve
awslocal dynamodb describe-table --table-name ls-lab9-prod-table
```

## Success Criteria
- [ ] `dev` plan shows `2 to add`
- [ ] `prod` plan scales buckets to 3 and enables versioning
- [ ] `prod` sets DynamoDB `read_capacity`/`write_capacity`; `dev` omits them
- [ ] An invalid `env` fails validation at plan time

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `Error: Invalid index` on `env_settings[var.env]` | Direct index of a missing key | Use `lookup(map, key, default)` for the fallback |
| DynamoDB error about capacity in `dev` | Capacity set while `PAY_PER_REQUEST` | Keep the `... == "PROVISIONED" ? 5 : null` guard |
| Adding a new env has no effect | New case not added to `env_settings` | Add the case *and* the validation list |

## Cleanup
```bash
terraform destroy -var-file=dev.tfvars -auto-approve
```

## Next Steps
Lab 10 generates nested configuration blocks programmatically with **`dynamic`
blocks** and tours Terraform's **built-in functions**.
