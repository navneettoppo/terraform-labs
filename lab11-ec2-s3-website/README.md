# Lab 11 - Modular EC2 + S3 Website with Remote State

| | |
|---|---|
| **Duration** | 60 minutes |
| **Difficulty** | Advanced |
| **Format** | Capstone Lab |
| **Module** | 11 - Modules, Multi-Service Stacks & Remote State |

## Overview

The capstone. It ties together everything from the earlier labs into one
**modular** stack that:

- provisions a **combination of EC2 and S3**,
- hosts an **HTML static website** on S3, and
- stores its **Terraform state in a LocalStack S3 bucket** with a **DynamoDB**
  table for state locking.

Unlike the language-feature labs, this lab is **not offline** - the S3 backend
must reach LocalStack during `terraform init`, so LocalStack has to be running.

```
lab11-ec2-s3-website/
|- backend.tf              # S3 remote state + DynamoDB lock (LocalStack)
|- provider.tf             # AWS provider pointed at LocalStack (s3, ec2, ddb...)
|- main.tf                 # wires the two modules together
|- variables.tf / locals.tf / outputs.tf / dev.tfvars
|- site/                   # index.html + error.html served from S3
|- scripts/bootstrap.sh    # creates the state bucket + lock table
`- modules/
   |- s3-website/          # bucket + website config + policy + HTML upload
   `- ec2-instance/        # security group + EC2 instance (Apache via user_data)
```

## Learning Objectives
- Compose a root module from two reusable child modules
- Pass one module output into another (website_endpoint -> website_url)
- Configure S3 static website hosting (index/error docs + public-read policy)
- Upload files with `aws_s3_object` + `fileset()`
- Launch an EC2 instance with a security group and `user_data`
- Configure an **S3 remote-state backend** with **DynamoDB locking**
- Bootstrap backend resources before `init`

## Files in this lab
| File | Purpose |
|---|---|
| `backend.tf` | `backend "s3"` - state in `ls-tf-state`, lock in `ls-tf-locks` |
| `provider.tf` | LocalStack endpoints for s3, ec2, dynamodb, iam, sts |
| `main.tf` | Calls `module.website` and `module.compute` |
| `modules/s3-website` | Bucket, website_configuration, public policy, HTML upload |
| `modules/ec2-instance` | Security group (dynamic ingress) + `aws_instance` |
| `site/*.html` | The static pages served from S3 |
| `scripts/bootstrap.sh` | Creates the state bucket + lock table via `awslocal` |

### Remote state + locking
```hcl
terraform {
  backend "s3" {
    bucket         = "ls-tf-state"
    key            = "lab11/terraform.tfstate"
    dynamodb_table = "ls-tf-locks"          # <- state locking
    endpoints = { s3 = "http://localhost:4566", dynamodb = "http://localhost:4566" }
    # ... LocalStack skip_* / use_path_style flags
  }
}
```
> Backend blocks **cannot use variables**, so these values are hard-coded to
> match `scripts/bootstrap.sh`.

## Prerequisites
- **Docker + LocalStack running** (this lab is not offline)
- **awslocal** - `pip install awscli-local`
- LocalStack **Community** covers S3/DynamoDB; **Pro** gives fuller EC2 fidelity

Start LocalStack:
```bash
localstack start -d
# or: docker run --rm -p 4566:4566 localstack/localstack
```

## Step 1 - Bootstrap the backend (one-time)

The state bucket and lock table must exist *before* `init`:
```bash
cd lab11-ec2-s3-website
bash scripts/bootstrap.sh
```
**Expected output (tail):** `==> Backend is ready. Now run: terraform init`

Verify:
```bash
awslocal s3 ls                                   # ls-tf-state
awslocal dynamodb list-tables                    # ls-tf-locks
```

## Step 2 - Initialise against the S3 backend

```bash
terraform init
```
**Expected:** `Successfully configured the backend "s3"! ... Terraform has been
successfully initialized!`

## Step 3 - Plan and apply

```bash
terraform plan  -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars -auto-approve
```
This creates the website bucket (+ HTML objects), its policy, an EC2 security
group, and the EC2 instance.

## Step 4 - Verify state landed in LocalStack

```bash
awslocal s3 ls s3://ls-tf-state/lab11/           # terraform.tfstate object
awslocal dynamodb scan --table-name ls-tf-locks  # lock rows appear during apply
```

## Step 5 - Browse the site

```bash
terraform output website_endpoint
curl http://ls-lab11-dev-site.s3-website.localhost.localstack.cloud:4566/
```

## Success Criteria
- [ ] `bootstrap.sh` creates `ls-tf-state` and `ls-tf-locks`
- [ ] `terraform init` configures the S3 backend successfully
- [ ] `apply` creates the S3 site, HTML objects, security group, and EC2 instance
- [ ] `terraform.tfstate` is stored under `s3://ls-tf-state/lab11/`
- [ ] The static `index.html` is reachable over the website endpoint

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `Failed to get existing workspaces: ... NoSuchBucket` | State bucket not created yet | Run `scripts/bootstrap.sh` before `terraform init` |
| `Error acquiring the state lock` | A previous run left a lock | `terraform force-unlock <LOCK_ID>` (only if safe) |
| EC2 attributes empty / stubbed | LocalStack Community mocks EC2 partially | Use LocalStack **Pro** for full EC2 fidelity |
| `init` cannot reach the backend | LocalStack not running on :4566 | Start LocalStack, retry `terraform init` |
| Website returns 403 | Public-read policy blocked | Ensure the public_access_block allows policies (it does here) |

## Cleanup
```bash
terraform destroy -var-file=dev.tfvars -auto-approve

# Optionally remove the backend resources too:
awslocal s3 rb s3://ls-tf-state --force
awslocal dynamodb delete-table --table-name ls-tf-locks
```

## From LocalStack to real AWS
Drop the `endpoints`, `skip_*`, `use_path_style`, and hard-coded
`access_key`/`secret_key` from `provider.tf` and `backend.tf`, supply real
credentials, and the exact same modules deploy to a live AWS account.
