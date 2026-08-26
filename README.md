# Terraform on LocalStack — Hands-On Labs

A progressive, self-paced workshop for learning **Terraform** against
**LocalStack** (a local AWS emulator) — no cloud account, no cost. The 11 labs
build from your first S3 bucket all the way to a modular EC2 + S3 website with
remote state and a GitOps CI pipeline.

This file is the **master index**: it links every lab, summarises what each one
teaches, and gives the quick-start commands. Open any lab folder's own
`README.md` for the full step-by-step guide.

---

## Table of Contents
- [Prerequisites](#prerequisites)
- [How the labs are organised](#how-the-labs-are-organised)
- [Labs at a glance](#labs-at-a-glance)
- [Lab index (intro + steps)](#lab-index-intro--steps)
  - [Lab 1 — Environment Setup](#lab-1--environment-setup)
  - [Lab 2 — First Resource](#lab-2--first-resource)
  - [Lab 3 — Parameterized Configuration](#lab-3--parameterized-configuration)
  - [Lab 4 — Multi-Service Stack](#lab-4--multi-service-stack)
  - [Lab 5 — Validation & Troubleshooting](#lab-5--validation--troubleshooting)
  - [Lab 6 — GitOps with GitHub Actions](#lab-6--gitops-with-github-actions)
  - [Lab 7 — Count & Conditionals](#lab-7--count--conditionals)
  - [Lab 8 — for_each Loops](#lab-8--for_each-loops)
  - [Lab 9 — Switch with Maps](#lab-9--switch-with-maps)
  - [Lab 10 — Dynamic Blocks & Functions](#lab-10--dynamic-blocks--functions)
  - [Lab 11 — Capstone: EC2 + S3 Website + Remote State](#lab-11--capstone-ec2--s3-website--remote-state)
- [Continuous Integration](#continuous-integration)
- [Repository layout](#repository-layout)
- [Common commands](#common-commands)
- [From LocalStack to real AWS](#from-localstack-to-real-aws)

---

## Prerequisites

| Tool | Purpose | Install |
|------|---------|---------|
| **Terraform** >= 1.9 | Infrastructure as code | https://developer.hashicorp.com/terraform/install |
| **Docker** | Runs the LocalStack container | https://docs.docker.com/get-docker/ |
| **LocalStack** | Emulates AWS locally on `:4566` | `pip install localstack` |
| **awslocal** | `aws` CLI pointed at LocalStack | `pip install awscli-local` |
| **tflocal** | `terraform` pointed at LocalStack | `pip install terraform-local` |

Start LocalStack once for the labs that need it:

```bash
localstack start -d
# or: docker run --rm -p 4566:4566 localstack/localstack
```

> **Offline plans:** labs 3, 6, 7, 8, 9 and 10 set
> `skip_requesting_account_id = true` and use create-only resources, so
> `terraform plan` runs **without** LocalStack. Labs that create/apply
> resources or use the remote-state backend (1, 2, 4, 5, 11) need LocalStack
> running.

---

## How the labs are organised

Work through them in order — each lab assumes the concepts of the previous one.

```
Foundations        Language features            Capstone
1  Setup           7  count + conditionals       11  Modular EC2 + S3
2  First resource  8  for_each loops                 website with remote
3  Variables       9  "switch" via maps              state (S3 + DynamoDB)
4  Modules         10 dynamic blocks + funcs
5  Testing
6  CI / GitOps
```

**Difficulty:** labs 1-2 Beginner · 3-6 Intermediate · 7-10 Language features ·
11 Advanced capstone.

---

## Labs at a glance

| # | Lab | Duration | Difficulty | Focus | Needs LocalStack? |
|---|-----|:---:|:---:|-------|:---:|
| 1 | [Environment Setup](lab01-environment-setup) | 30m | Beginner | Toolchain: Docker, LocalStack, Terraform, `tflocal`/`awslocal` | yes |
| 2 | [First Resource](lab02-first-resource) | 35m | Beginner+ | First S3 bucket; full `init -> plan -> apply -> destroy` lifecycle | yes |
| 3 | [Parameterized Config](lab03-parameterized-config) | 35m | Beginner+ | `variables`, `locals`, input validation, `.tfvars` | plan offline |
| 4 | [Multi-Service Stack](lab04-multi-service-stack) | 40m | Intermediate | **Modules** (S3 + SQS + Lambda) and resource wiring | yes |
| 5 | [Validation & Troubleshooting](lab05-validation-troubleshooting) | 25m | Intermediate | Debugging + native `.tftest.hcl` tests | yes |
| 6 | [GitOps + GitHub Actions](lab06-gitops-github-actions) | 40m | Intermediate | **CI/CD**: plan-on-PR, apply-on-merge | plan offline |
| 7 | [Count & Conditionals](lab07-count-and-conditionals) | 30m | Intermediate | `count`, conditional creation, ternaries, splat/`one()` | plan offline |
| 8 | [for_each Loops](lab08-for-each-loops) | 35m | Intermediate | `for_each` over maps/sets, `for` expressions | plan offline |
| 9 | [Switch with Maps](lab09-switch-with-maps) | 30m | Intermediate | "switch" via `lookup()` maps, per-env config | plan offline |
| 10 | [Dynamic & Functions](lab10-dynamic-and-functions) | 35m | Intermediate | `dynamic` blocks, built-in functions, `optional()` | plan offline |
| 11 | [Capstone: EC2 + S3 Website](lab11-ec2-s3-website) | 60m | Advanced | Modular EC2 + S3 site + **remote state (S3 + DynamoDB)** | yes |

---

## Lab index (intro + steps)

### Lab 1 — Environment Setup
Verify your toolchain is wired up: Docker, LocalStack on `:4566`, Terraform, and
the `tflocal`/`awslocal` wrappers. You confirm connectivity before writing any
real config.

```bash
cd lab01-environment-setup
localstack start -d
terraform init
terraform plan
```
Full guide -> [lab01-environment-setup/README.md](lab01-environment-setup/README.md)

### Lab 2 — First Resource
Create your first real AWS resource — an S3 bucket — and walk the complete
Terraform lifecycle: `init -> plan -> apply -> destroy`, inspecting state and the
LocalStack resource along the way.

```bash
cd lab02-first-resource
terraform init
terraform apply -auto-approve
awslocal s3 ls
```
Full guide -> [lab02-first-resource/README.md](lab02-first-resource/README.md)

### Lab 3 — Parameterized Configuration
Replace hard-coded values with `variables`, `locals`, and `.tfvars`, and add
input **validation** so bad values fail fast. Plans run offline.

```bash
cd lab03-parameterized-config
terraform init
terraform plan -var-file=dev.tfvars
```
Full guide -> [lab03-parameterized-config/README.md](lab03-parameterized-config/README.md)

### Lab 4 — Multi-Service Stack
Compose reusable **modules** into one stack (S3 + SQS + Lambda) and wire outputs
of one resource into the inputs of another.

```bash
cd lab04-multi-service-stack
terraform init
terraform apply -var-file=dev.tfvars -auto-approve
```
Full guide -> [lab04-multi-service-stack/README.md](lab04-multi-service-stack/README.md)

### Lab 5 — Validation & Troubleshooting
Learn to debug Terraform: read error messages, use `validate`/`fmt`, and write
native `.tftest.hcl` tests to assert behaviour.

```bash
cd lab05-validation-troubleshooting
terraform validate
terraform test
```
Full guide -> [lab05-validation-troubleshooting/README.md](lab05-validation-troubleshooting/README.md)

### Lab 6 — GitOps with GitHub Actions
A CI/CD flow: `terraform plan` on every PR (posted as a comment) and
`terraform apply` on merge to `main`. The plan stage runs **offline**; apply
targets LocalStack.

```bash
cd lab06-gitops-github-actions
terraform init
terraform plan -var-file=dev.tfvars   # offline
```
Full guide -> [lab06-gitops-github-actions/README.md](lab06-gitops-github-actions/README.md)

### Lab 7 — Count & Conditionals
Meta-arguments: scale resources with `count = var.n`, create-or-skip with
`count = cond ? 1 : 0`, ternaries in `locals`, and the `[*]` splat / `one()`.

```bash
cd lab07-count-and-conditionals
terraform init
terraform plan -var-file=dev.tfvars   # Plan: 4 to add
```
Full guide -> [lab07-count-and-conditionals/README.md](lab07-count-and-conditionals/README.md)

### Lab 8 — for_each Loops
Iterate with `for_each` over a `map(object)` and a `set(string)`, filter with a
`for` expression, and transform collections.

```bash
cd lab08-for-each-loops
terraform init
terraform plan -var-file=dev.tfvars   # Plan: 8 to add
```
Full guide -> [lab08-for-each-loops/README.md](lab08-for-each-loops/README.md)

### Lab 9 — Switch with Maps
Terraform has no `switch`; the idiom is a **map keyed by a selector** resolved
with `lookup(map, key, default)` for clean per-environment config.

```bash
cd lab09-switch-with-maps
terraform init
terraform plan -var-file=dev.tfvars   # Plan: 2 to add
```
Full guide -> [lab09-switch-with-maps/README.md](lab09-switch-with-maps/README.md)

### Lab 10 — Dynamic Blocks & Functions
Generate nested config with `dynamic` blocks, use `optional()` object
attributes, and apply built-in functions (`merge`, `join`, `jsonencode`,
`format`, `replace`, ...).

```bash
cd lab10-dynamic-and-functions
terraform init
terraform plan -var-file=dev.tfvars   # Plan: 2 to add
```
Full guide -> [lab10-dynamic-and-functions/README.md](lab10-dynamic-and-functions/README.md)

### Lab 11 — Capstone: EC2 + S3 Website + Remote State
The finale. A **modular** stack that combines **EC2 and S3**, hosts an HTML
static website on S3, and stores **Terraform state in a LocalStack S3 bucket**
with a **DynamoDB** lock table. This lab is not offline — LocalStack must be
running for the backend.

```bash
cd lab11-ec2-s3-website
bash scripts/bootstrap.sh     # create the state bucket + lock table
terraform init                # initialise the S3 backend
terraform apply -var-file=dev.tfvars -auto-approve
terraform output website_endpoint
```
Full guide -> [lab11-ec2-s3-website/README.md](lab11-ec2-s3-website/README.md)

---

## Continuous Integration

Two GitHub Actions workflows live in [`.github/workflows`](.github/workflows):

| Workflow | Trigger | What it does |
|----------|---------|--------------|
| `tf-local.yml` | PR / push touching `lab06-**` | GitOps flow - `plan` on PRs (posted as a PR comment), `apply` on merge to `main` (LocalStack). |
| `tf-labs-validate.yml` | PR / push touching `lab07`-`lab10` | **Matrix** job running `fmt -> init -> validate -> plan` for each language-feature lab. |

Both run `fmt`/`validate`/`plan` offline (no LocalStack needed for the plan
stage). The `apply` job in `tf-local.yml` provisions against LocalStack.

> **Note:** GitHub-hosted runners are currently disabled for this repository by
> org policy, so CI runs need a **self-hosted runner** (or an admin to re-enable
> hosted runners). Every lab is verified locally regardless.

---

## Repository layout

```
.
|- .github/workflows/          # CI pipelines
|- lab01-environment-setup/
|- lab02-first-resource/
|- lab03-parameterized-config/
|- lab04-multi-service-stack/   # modules: s3-bucket, sqs-queue, lambda-fn
|- lab05-validation-troubleshooting/
|- lab06-gitops-github-actions/ # modules: s3-bucket, dynamodb-table
|- lab07-count-and-conditionals/
|- lab08-for-each-loops/
|- lab09-switch-with-maps/
|- lab10-dynamic-and-functions/
`- lab11-ec2-s3-website/       # modules: s3-website, ec2-instance + remote state
```

## Common commands

```bash
terraform fmt -recursive          # format
terraform validate                # static validation
terraform plan  -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars -auto-approve
terraform destroy -var-file=dev.tfvars -auto-approve
awslocal s3 ls                    # inspect LocalStack resources
```

## From LocalStack to real AWS

Every lab's `provider.tf` targets LocalStack via `endpoints`, dummy
`test`/`test` credentials, and `skip_*` flags. To run against a real account,
remove the `endpoints` block and the `skip_*`/`s3_use_path_style` settings, and
supply real credentials (env vars, a named profile, or OIDC in CI).
