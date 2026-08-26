# Lab 6 — Terraform GitOps with GitHub Actions (tflocal)

| | |
|---|---|
| **Duration** | 40 minutes |
| **Difficulty** | Intermediate |
| **Format** | Guided Lab (extension beyond the original workshop's 5 labs) |

## Overview

Every previous lab ran Terraform from your own terminal. In real teams,
infrastructure changes go through **GitOps**: the desired state lives in
version control, a pull request shows the *proposed* diff (`plan`) for human
review, and merging to the trunk branch triggers the *actual* change
(`apply`) — automatically, consistently, and with an audit trail.

This lab builds that loop end-to-end using GitHub Actions, but keeps the
zero-cost, zero-secrets spirit of the workshop: both the `plan` and `apply`
jobs spin up a disposable **LocalStack service container** inside the runner
instead of touching a real AWS account.

## Architecture

```
 developer                 GitHub                          GitHub Actions runner
┌──────────┐   opens PR   ┌─────────┐   triggers    ┌────────────────────────────┐
│ edit .tf/  │────────────▶│  PR     │──────────────▶│ plan job:                 │
│ .tfvars   │              │ (main)  │                │  1. start LocalStack       │
└──────────┘              └────┬────┘                │     service container      │
                                │                      │  2. tflocal fmt/validate   │
                                │ merge                │  3. tflocal plan           │
                                ▼                      │  4. comment plan on PR     │
                          ┌─────────┐                  └────────────────────────────┘
                          │  main   │   triggers    ┌────────────────────────────┐
                          │ branch  │──────────────▶│ apply job (env-gated):     │
                          └─────────┘                │  1. start LocalStack       │
                                                       │  2. tflocal apply          │
                                                       │  3. print outputs          │
                                                       └────────────────────────────┘
```

## Learning Objectives
- Understand the GitOps loop: **propose (PR) -> review (plan) -> merge (apply)**
- Structure infrastructure as **reusable child modules** composed by a root module
- Run LocalStack as a GitHub Actions **service container** with a health check
- Use `tflocal` inside CI exactly as you would on your laptop
- Post `terraform plan` output as an automated PR comment for human review
- Gate `apply` to only run on `main`, optionally behind a GitHub **Environment** approval

## Directory Structure
```
lab06-gitops-github-actions/
├── provider.tf          # LocalStack endpoints: s3, dynamodb
├── main.tf              # Root: composes the two child modules
├── variables.tf         # bucket_name, table_name, env
├── outputs.tf           # Surfaces each module's key outputs
├── dev.tfvars           # Concrete values for local runs and CI
├── .github/workflows/terraform-gitops.yml
└── modules/
    ├── s3-bucket/       main.tf · variables.tf · outputs.tf
    └── dynamodb-table/  main.tf · variables.tf · outputs.tf
```

This mirrors Lab 4's module pattern (small, focused modules with a clear
input/output contract, wired together by a root module) — but applies it to
a GitOps pipeline instead of a single local `apply`.

### Module contract (input variables in, outputs out)
| Module | Inputs | Outputs |
|---|---|---|
| `s3-bucket` | `bucket_name`, `tags` | `name`, `arn` |
| `dynamodb-table` | `table_name`, `hash_key` (default `id`), `tags` | `name`, `arn` |

The root `main.tf` computes `local.common_tags` once (from `var.env`) and
passes it into both modules — a change to tagging logic only needs to
happen in one place:

```hcl
module "bucket" {
  source      = "./modules/s3-bucket"
  bucket_name = var.bucket_name
  tags        = local.common_tags
}

module "table" {
  source     = "./modules/dynamodb-table"
  table_name = var.table_name
  hash_key   = "id"
  tags       = local.common_tags
}
```

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | LocalStack provider with `s3` + `dynamodb` endpoints |
| `variables.tf` | `bucket_name`, `table_name`, `env` |
| `main.tf` | Root module — composes `module.bucket` and `module.table`, computes shared tags |
| `outputs.tf` | Names & ARNs, read from each module's outputs |
| `dev.tfvars` | Concrete values used by both local runs and the CI pipeline |
| `modules/s3-bucket/` | Reusable S3 bucket module |
| `modules/dynamodb-table/` | Reusable DynamoDB table module |
| `.github/workflows/terraform-gitops.yml` | The pipeline itself (see below) |

## The pipeline, job by job

### `plan` job — runs on every pull request
Triggers on `pull_request` events touching this lab's directory.
1. Starts `localstack/localstack:latest` as a **service container** with a
   `curl`-based health check (`--health-cmd`), so the job waits until
   LocalStack is actually ready instead of racing it.
2. Installs Terraform (`hashicorp/setup-terraform`) and `tflocal` (via `pipx`).
3. Runs `terraform fmt -check -recursive` — fails fast on style issues.
4. `tflocal init` -> `tflocal validate` -> `tflocal plan -out=tfplan`,
   capturing output to `plan.txt`.
5. Uses `actions/github-script` to post `plan.txt`'s contents as a **PR
   comment**, so reviewers see the exact diff without checking out the branch.
6. If the plan step failed, the job still fails overall (via
   `continue-on-error` + an explicit check) — but you get the plan output
   *and* the failure, not just a red X.

### `apply` job — runs on push to `main` (i.e., after a PR merges)
1. Starts a **fresh** LocalStack service container (state does not persist
   between the `plan` and `apply` jobs, or between separate `apply` runs, in
   this demo configuration).
2. `tflocal init` -> `tflocal apply -auto-approve -var-file=dev.tfvars`.
3. Prints `tflocal output` so the run log shows exactly what was created.
4. Scoped to the `gitops-demo` GitHub **Environment** — add a required
   reviewer there to force manual approval before `apply` executes, even
   after merge.

## Try it locally first (before touching CI)

```bash
cd lab06-gitops-github-actions
tflocal init
tflocal plan -var-file=dev.tfvars
tflocal apply -var-file=dev.tfvars -auto-approve
tflocal output
```

## Step-by-Step Guide: Wire up the GitHub Actions pipeline

Follow these steps in order. By the end, every PR will show a `plan`
comment automatically, and infrastructure will only be provisioned
(`apply`) once a human has approved the change.

### Step 1 — Push this repo to GitHub
```bash
git add lab06-gitops-github-actions
git commit -m "Add lab6 GitOps workflow"
git push origin main
```
The workflow only triggers on changes under `lab06-gitops-github-actions/**`,
so unrelated commits elsewhere in the repo won't run it.

### Step 2 — Allow the workflow to comment on PRs
GitHub's default `GITHUB_TOKEN` permissions can be read-only depending on
your org/repo settings.
1. Go to **Settings → Actions → General** on the repo.
2. Under **Workflow permissions**, select **Read and write permissions**
   (this lets the `plan` job post PR comments via `actions/github-script`).
3. Click **Save**.

### Step 3 — Protect the `main` branch (require PR approval before merge)
1. Go to **Settings → Branches**.
2. Under **Branch protection rules**, click **Add rule** (or **Add branch
   ruleset**).
3. Branch name pattern: `main`.
4. Enable:
   - **Require a pull request before merging**
   - **Require approvals** → set to at least `1`
   - **Require status checks to pass before merging** → search for and
     select the `plan` job so a PR can't merge until `tflocal plan` succeeds.
5. Click **Create** / **Save changes**.

This ensures nobody can push straight to `main` and trigger `apply`
without going through a reviewed, approved PR first.

### Step 4 — Gate `apply` behind a manual approval (GitHub Environment)
This is what makes the pipeline require **explicit sign-off before
provisioning**, separate from the PR review itself.
1. Go to **Settings → Environments → New environment**.
2. Name it exactly `gitops-demo` (matches the `environment:` key in the
   `apply` job of `terraform-gitops.yml`).
3. Under **Deployment protection rules**, enable **Required reviewers** and
   add yourself (or your team) as a reviewer.
4. Click **Save protection rules**.

Now, even after a PR is approved and merged, the `apply` job will pause
and wait in the Actions tab until a required reviewer clicks **Approve and
deploy**.

### Step 5 — Open a PR to see the `plan`
1. Create a branch and edit `dev.tfvars` (e.g. change `bucket_name` to
   `ls-tf-gitops-006-v2`).
2. Push the branch and open a PR against `main`.
3. Watch the **Actions** tab — the `plan` job spins up LocalStack, runs
   `terraform fmt -check`, `tflocal validate`, and `tflocal plan`.
4. Within a minute or two, a bot comment appears on the PR showing the full
   `terraform plan` output — this is the human-review gate GitOps is built
   around.

### Step 6 — Review and approve the PR
1. A teammate (or you, from another account) reviews the plan comment and
   the code diff.
2. Click **Review changes → Approve** on the PR.
3. Once the required `plan` status check is green and the approval is in,
   the **Merge pull request** button becomes active.

### Step 7 — Merge, then approve the deployment
1. Click **Merge pull request**. This triggers the `apply` job (on `push`
   to `main`).
2. Go to the **Actions** tab — the `apply` run will show **Waiting for
   review** because of the `gitops-demo` environment's required reviewers.
3. Click into the run → **Review deployments** → select `gitops-demo` →
   **Approve and deploy**.
4. The job resumes: fresh LocalStack container starts, `tflocal init` ->
   `tflocal apply -auto-approve` runs, and `tflocal output` prints the
   created bucket/table names & ARNs in the log.

### Step 8 — Verify
- Confirm the `apply` job finished green in the Actions tab.
- Confirm the logged outputs match what the `plan` comment predicted.

### Recap of the flow
```
edit .tf/.tfvars -> open PR -> plan job runs -> plan posted as PR comment
   -> reviewer approves PR -> merge to main -> apply job starts
   -> required reviewer approves the environment -> apply runs -> outputs printed
```

## Going from tflocal to real AWS

This lab intentionally uses `tflocal` and `test`/`test` mock creds so the
whole pipeline runs with zero cloud cost and zero secrets. To promote it to
a real environment, change only the CI-facing pieces — the `.tf` files
barely need to move:

| tflocal demo | Real AWS production |
|---|---|
| `provider.tf` mock creds + `endpoints {}` | Plain `provider "aws" {}`, no mock fields |
| `tflocal` commands in the workflow | Plain `terraform` commands |
| No auth needed (LocalStack ignores creds) | `aws-actions/configure-aws-credentials` with **OIDC**, no long-lived secrets |
| Local `terraform.tfstate` per job (throwaway) | Remote backend — S3 bucket + DynamoDB lock table |
| Any branch can theoretically apply | Environment protection rules + required reviewers enforced |

## Success Criteria
- [ ] Opening a PR against this lab's path produces a `plan` comment showing the intended changes
- [ ] Merging to `main` triggers a successful `apply` job in the Actions tab
- [ ] The `apply` job's log shows `tflocal output` with bucket/table names & ARNs
- [ ] Local `tflocal destroy -var-file=dev.tfvars` cleans up your own sandbox run

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `plan` job never starts | Workflow's `paths:` filter doesn't match your change | Ensure your diff touches a file under `lab06-gitops-github-actions/` |
| Service container health check times out | LocalStack image pull is slow on a cold runner | Re-run the job; consider caching or a smaller `SERVICES` list |
| PR comment step fails with a permissions error | Default `GITHUB_TOKEN` permissions too restrictive | Ensure the repo/workflow allows `pull-requests: write` (Settings → Actions → Workflow permissions) |
| `apply` job resources differ from what you saw in `plan` | Each job starts a **brand-new** LocalStack container — no shared state | Expected in this demo; add a remote backend if you need persistence across jobs |

## Cleanup
```bash
tflocal destroy -var-file=dev.tfvars -auto-approve
```

> Tip: because both CI jobs spin up a fresh LocalStack container, `apply`
> runs against empty state each time in this demo — pair it with an
> S3/tflocal remote backend if you want infrastructure (and its state) to
> persist across pipeline runs, just like a real environment would.

## Workshop Wrap-Up
This lab closes the loop from the original 5-lab workshop: Lab 1 got your
toolchain working, Lab 2 created your first resource, Lab 3 parameterized
it, Lab 4 composed it into a real multi-service stack, Lab 5 taught you to
test and debug it — and Lab 6 shows how all of that runs unattended, on
every commit, exactly the way a real team would operate it.

<!-- trigger plan pipeline -->
