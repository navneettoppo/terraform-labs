# Lab 3 — Parameterized Configuration

| | |
|---|---|
| **Duration** | 35 minutes |
| **Difficulty** | Beginner+ |
| **Format** | Guided Lab |
| **Module** | 4 · Variables, Outputs & State |

## Overview

Lab 2's bucket had every value hardcoded — the name, the tags, the
environment. That doesn't scale past a single demo bucket. This lab
refactors that same stack into a **parameterized configuration**: typed
input variables (with validation), computed `locals`, per-environment
`.tfvars` files, and outputs that expose the values other code (or CI) might
need.

It also introduces Terraform **state** conceptually — the JSON file that
maps your `.tf` code to the real (LocalStack) resources it created.

## Learning Objectives
- Declare input variables with types, defaults, and `validation` blocks
- Move hardcoded values into an environment-specific `dev.tfvars` file
- Use `locals` to compute values once and reuse them (e.g. common tags)
- Expose `bucket_name` and `bucket_arn` as outputs
- Understand what Terraform state is for, and how to inspect it safely

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | Unchanged from Lab 2 — variables don't touch the provider |
| `variables.tf` | `bucket_name` (regex-validated), `env`, `tags` |
| `locals.tf` | `common_tags` computed from `var.env` |
| `main.tf` | S3 bucket built from variables/locals instead of literals |
| `outputs.tf` | `bucket_name`, `bucket_arn` |
| `dev.tfvars` | Concrete values for the `dev` environment (would be `.gitignore`d in a real repo — committed here only for lab convenience) |

### Variable validation, explained
```hcl
variable "bucket_name" {
  type        = string
  description = "S3 bucket name"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,63}$", var.bucket_name))
    error_message = "Use 3-63 lowercase chars, digits, or hyphens."
  }
}
```
`validation` blocks run at `plan` time, *before* any API call — so a bad
bucket name fails fast locally instead of erroring out mid-`apply` against
LocalStack (or, worse, real AWS).

## Step 1 — Apply with the dev tfvars file

```bash
cd lab03-parameterized-config
tflocal init
tflocal apply -var-file=dev.tfvars
```

**Expected output (tail):**
```
Plan: 1 to add, 0 to change, 0 to destroy.
...
Outputs:
bucket_arn  = "arn:aws:s3:::ls-tf-demo-003"
bucket_name = "ls-tf-demo-003"
```

## Step 2 — Read the outputs

```bash
tflocal output
tflocal output -json bucket_arn     # scriptable / CI-friendly form
```

## Step 3 — Prove parameterization works

Edit `dev.tfvars`, change `env = "dev"` to `env = "qa"`, then re-plan:

```bash
tflocal plan -var-file=dev.tfvars
```
You should see an **in-place update** (tags change) rather than a
destroy/recreate — because `common_tags` recomputes but `bucket_name`
(the resource's identity) doesn't change.

## Step 4 — Inspect state (read-only, never hand-edit it)

```bash
tflocal state list                        # aws_s3_bucket.demo
tflocal state show aws_s3_bucket.demo     # full attributes
jq '.resources[] | .type' terraform.tfstate
```

## Success Criteria
- [ ] `tflocal apply -var-file=dev.tfvars` succeeds
- [ ] `tflocal output` prints both `bucket_name` and `bucket_arn`
- [ ] Changing `dev.tfvars` and re-planning shows a clean, expected diff
- [ ] An invalid `bucket_name` (e.g. uppercase letters) fails at `plan` with your custom `error_message`

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `tflocal plan` with no `-var-file` prompts for `bucket_name` interactively | `bucket_name` has no default | Always pass `-var-file=dev.tfvars`, or add a default for local iteration |
| Validation error even with a valid-looking name | Trailing whitespace/newline in `.tfvars` value | Re-save the file, check for stray characters |
| Renaming `bucket_name` in `dev.tfvars` destroys and recreates the bucket | Expected — `bucket` is the resource's unique identifier in S3 | This is normal Terraform behavior, not a bug |

## Cleanup
```bash
tflocal destroy -var-file=dev.tfvars -auto-approve
```

## Next Steps
Lab 4 takes this parameterization pattern and applies it at the **module**
level — splitting S3, SQS, and Lambda into reusable child modules composed
from one root `main.tf`.
