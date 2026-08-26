# Lab 1 — Environment Setup & Validation

| | |
|---|---|
| **Duration** | 30 minutes |
| **Difficulty** | Beginner |
| **Format** | Guided Lab |
| **Module** | 2 · Terraform Core Concepts (workshop intro) |

## Overview

Before writing any infrastructure code, you need a working local toolchain:
Docker to run LocalStack, LocalStack itself to emulate AWS, Terraform to
declare infrastructure, and the `tflocal`/`awslocal` wrappers that point the
standard AWS/Terraform CLIs at your local emulator instead of real AWS.

This lab has no "interesting" infrastructure in it — its only goal is to
prove that every link in that chain works, so that Labs 2–6 aren't derailed
by tooling problems.

```
 you  --terraform-->  tflocal  --HTTP:4566-->  LocalStack container --> emulated AWS APIs
                                                        ^
                                                        |
 you  --aws cli-->    awslocal ----------------------- +
```

## Learning Objectives
- Install Docker, Terraform, `awslocal`, and `tflocal`
- Start LocalStack and verify the health endpoint
- Initialize a Terraform workspace targeting LocalStack
- Validate the toolchain end-to-end before building real stacks

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | Minimal LocalStack provider block (mock creds, S3 endpoint only) |
| `main.tf` | A single throwaway `aws_s3_bucket` used purely to prove `init`/`plan` work |

## Prerequisites

Install and confirm each tool individually — don't skip the version checks,
they catch 90% of "it doesn't work" issues before you start:

```bash
docker --version                 # Docker >= 20.x
terraform --version              # Terraform >= 1.6.x
docker pull localstack/localstack

pipx install terraform-local     # provides: tflocal
pipx install awscli-local        # provides: awslocal

code --version                   # or your editor of choice
git --version
```

> If any command errors with "command not found," re-run
> `setup_localstack.sh` in the repo root, or install the missing tool
> manually before continuing.

## Step 1 — Start LocalStack & Validate

```bash
# 1) Start the LocalStack container
docker run -d --name localstack \
  -p 4566:4566 \
  -e LOCALSTACK_AUTH_TOKEN=<your-token> \
  localstack/localstack:latest

# 2) Health check — wait until services report "available"/"running"
curl -s http://localhost:4566/_localstack/health | jq

# 3) AWS API check — should return LocalStack's mock account
awslocal sts get-caller-identity
```

**Expected output for step 3:**
```json
{
    "UserId": "AIDACKCEVSQ6C2EXAMPLE",
    "Account": "000000000000",
    "Arn": "arn:aws:iam::000000000000:root"
}
```
The account ID `000000000000` is LocalStack's constant mock root account —
seeing this confirms `awslocal` is talking to LocalStack, not real AWS.

> No auth token yet? Community edition works fine without one for this lab —
> just omit the `-e LOCALSTACK_AUTH_TOKEN=...` flag.

## Step 2 — Initialize Terraform Workspace

```bash
cd lab01-environment-setup

tflocal init        # downloads the aws provider, creates .terraform/
tflocal validate    # checks syntax and references, no API calls
tflocal plan         # shows what *would* be created (1 to add)
```

`tflocal` is a drop-in wrapper around `terraform` — it auto-injects the
`endpoints {}` block pointing every AWS service at `http://localhost:4566`, so
you don't have to hand-write it for quick experiments. This lab keeps an
explicit `provider.tf` anyway so you can see exactly what `tflocal` is doing
under the hood.

## Success Criteria
- [ ] `tflocal init` succeeds without provider download errors
- [ ] `curl http://localhost:4566/_localstack/health` returns `"available"`/`"running"` for base services (s3, sts)
- [ ] `awslocal sts get-caller-identity` returns account `000000000000`
- [ ] `tflocal plan` shows `Plan: 1 to add, 0 to change, 0 to destroy`

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `curl: (7) Failed to connect to localhost port 4566` | LocalStack container isn't running | `docker ps` — restart with the `docker run` command above |
| `tflocal init` tries to hit `registry.terraform.io` and fails | Using plain `terraform` instead of `tflocal`, no network | Use `tflocal`, or check outbound network access for provider download |
| `awslocal` not found | `pipx` bin dir not on `PATH` | `pipx ensurepath`, then open a new shell |
| Docker commands need `sudo` every time | User not in `docker` group yet | `sudo usermod -aG docker $(whoami)`, then log out/in or `newgrp docker` |

## Cleanup
```bash
tflocal destroy -auto-approve
docker rm -f localstack   # optional — stops/removes the container entirely
```

## Next Steps
Keep this terminal (and the LocalStack container) running — **Lab 2** builds
directly on this same toolchain and reuses this lab's `provider.tf` as its
starting point.
