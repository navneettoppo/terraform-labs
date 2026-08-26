# Lab 2 — First Local AWS Resource

| | |
|---|---|
| **Duration** | 35 minutes |
| **Difficulty** | Beginner+ |
| **Format** | Guided Lab |
| **Module** | 3 · LocalStack + Terraform Integration |

## Overview

Lab 1 proved the toolchain works. This lab creates your **first real
resource** — an S3 bucket — and walks through the complete Terraform
lifecycle (`init` → `plan` → `apply` → verify → `destroy`) while also
introducing the two files every subsequent lab builds on: `provider.tf` and
`outputs.tf`.

## Learning Objectives
- Configure a provider block targeting LocalStack (mock creds + endpoint overrides)
- Define and apply an `aws_s3_bucket` resource with tags
- Run the full lifecycle: `tflocal init` / `plan` / `apply` / `destroy`
- Verify the bucket exists using `awslocal s3`, independent of Terraform state
- Expose a resource attribute via an `output` block

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | Mock creds (`test`/`test`) + S3 endpoint override — **reused unchanged by every later lab** |
| `main.tf` | Declares one `aws_s3_bucket` with `env`/`owner` tags |
| `outputs.tf` | Exposes `bucket_name` so it can be scripted or chained |

### `provider.tf` explained
```hcl
provider "aws" {
  access_key                  = "test"   # any non-empty string works — LocalStack doesn't check it
  secret_key                  = "test"
  region                      = "us-east-1"
  s3_use_path_style           = true     # http://localhost:4566/bucket/key instead of virtual-hosted DNS
  skip_credentials_validation = true     # skip a real STS call to validate creds
  skip_metadata_api_check     = true     # don't try to reach EC2 instance metadata (irrelevant locally)

  endpoints {
    s3 = "http://localhost:4566"         # redirect S3 API calls to the LocalStack edge port
  }
}
```
Every field here exists to stop the AWS provider from trying to reach *real*
AWS services or *real* credential sources — without them, `tflocal` (and a
plain `terraform` pointed at LocalStack) would hang or error out on startup
checks.

## Step 1 — Apply

```bash
cd lab02-first-resource
tflocal init
tflocal apply -auto-approve
```

**Expected output (tail):**
```
Plan: 1 to add, 0 to change, 0 to destroy.
aws_s3_bucket.demo: Creating...
aws_s3_bucket.demo: Creation complete after 0s [id=ls-tf-demo-001]

Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

Outputs:
bucket_name = "ls-tf-demo-001"
```

## Step 2 — Verify with awslocal (bypasses Terraform state entirely)

```bash
awslocal s3 ls
awslocal s3 ls s3://ls-tf-demo-001/
```
This step matters: Terraform *thinks* the bucket exists because it's in
state, but `awslocal` asks LocalStack directly — a good habit for catching
drift or a corrupted state file later.

## Step 3 — Put/Get an object

```bash
echo "hello" > /tmp/hello.txt
awslocal s3 cp /tmp/hello.txt s3://ls-tf-demo-001/hello.txt
awslocal s3 cp s3://ls-tf-demo-001/hello.txt -   # print it back
```

## Step 4 — Inspect Terraform state

```bash
tflocal output              # bucket_name = "ls-tf-demo-001"
tflocal state list           # aws_s3_bucket.demo
tflocal show                 # full resource attributes as Terraform sees them
```

## Success Criteria
- [ ] `tflocal apply` completes with `1 added, 0 changed, 0 destroyed`
- [ ] `awslocal s3 ls` shows `ls-tf-demo-001`
- [ ] You can put and read back an object in the bucket
- [ ] `tflocal state list` shows `aws_s3_bucket.demo`

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `BucketAlreadyExists` on apply | Bucket left over from a previous run/lab | `awslocal s3 rb s3://ls-tf-demo-001 --force`, or rename `bucket` in `main.tf` |
| `dial tcp [::1]:4566: connect: connection refused` | LocalStack container stopped | `docker start localstack` (from Lab 1) |
| Tags don't show in `awslocal s3api get-bucket-tagging` | Ran `awslocal` command before `apply` finished | Re-run after `apply complete` message |

## Cleanup
```bash
tflocal destroy -auto-approve
```

## Next Steps
**Save this `provider.tf`** — Lab 3 (and every lab after it) reuses it as-is.
Lab 3 takes this exact bucket and refactors the hardcoded values into
variables, `tfvars`, and computed locals.
