# Lab 5 — Validation & Troubleshooting

| | |
|---|---|
| **Duration** | 25 minutes |
| **Difficulty** | Intermediate |
| **Format** | Guided Lab |
| **Module** | 6 · Testing & Validation |

## Overview

Every previous lab assumed things go right. This lab deliberately breaks
something, walks through *diagnosing* it the way you would in the real
world, fixes it, and cleans up — while also introducing Terraform's native
`.tftest.hcl` testing framework.

The goal isn't just "fix the bug" — it's building the muscle memory of
*where to look* when Terraform or LocalStack misbehaves.

## Learning Objectives
- Write a minimal `.tftest.hcl` file with one `run` + `assert` block
- Intentionally break the provider endpoint and observe the resulting error
- Diagnose the root cause using `fmt`, `validate`, `plan`, and `TF_LOG=DEBUG`
- Fix the configuration, re-apply, re-test, then `destroy` cleanly

## Files in this lab
| File | Purpose |
|---|---|
| `provider.tf` | The **working** LocalStack provider (reused unchanged from Lab 2) |
| `main.tf` | S3 bucket `ls-tf-demo-005` with tags |
| `outputs.tf` | `bucket_name` |
| `tests/basic.tftest.hcl` | One `run` block: `apply`, then assert `bucket_name` equals the expected value |
| `provider.tf.broken-example` | A seeded bug (wrong port `4567` instead of `4566`) used for the diagnosis exercise below |

### The test file, explained
```hcl
run "creates_bucket_with_expected_name" {
  command = apply     # actually applies against LocalStack, then tears down

  assert {
    condition     = output.bucket_name == "ls-tf-demo-005"
    error_message = "Expected bucket_name output to equal 'ls-tf-demo-005'"
  }
}
```
`terraform test` (native since Terraform 1.6) spins up real infrastructure
against whatever provider is configured — pointed at LocalStack, this means
each test run is fast, free, and fully disposable.

## Step 1 — Run the test (should pass)

```bash
cd lab05-validation-troubleshooting
tflocal test
```
**Expected output:**
```
tests/basic.tftest.hcl... in progress
  run "creates_bucket_with_expected_name"... pass
tests/basic.tftest.hcl... tearing down
tests/basic.tftest.hcl... pass

Success! 1 passed, 0 failed.
```

## Step 2 — Break it on purpose

> ⚠️ **Use plain `terraform` for this step, not `tflocal`.** `tflocal` is a
> convenience wrapper that auto-injects/overrides the `endpoints {}` block
> with the correct LocalStack URLs on every run — so it will silently
> *mask* the seeded bug below and everything will "just work." Bypassing
> that auto-injection (by calling `terraform` directly) is what makes this
> a useful diagnosis exercise instead of a no-op. This distinction is itself
> a good lesson: know which tool is doing magic for you before you trust its output.

```bash
cp provider.tf provider.tf.bak
cp provider.tf.broken-example provider.tf
terraform init -input=false
terraform apply -auto-approve
```
**Expected error (abbreviated, after Terraform retries and times out):**
```
Error: Request cancelled
  with aws_s3_bucket.demo,
  on main.tf line 1, in resource "aws_s3_bucket" "demo":
   1: resource "aws_s3_bucket" "demo" {

The plugin.(*GRPCProvider).ApplyResourceChange request was cancelled.
```
Terraform tried to reach the S3 endpoint at port `4567` — but LocalStack is
only listening on `4566` — so the API call never connects and eventually
times out/cancels.

## Step 3 — Diagnose it like you would in the real world

Work through this checklist top to bottom; it mirrors the "Validation
Strategies & Debugging" module from the workshop:

```bash
# 1) Rule out syntax/reference errors first
terraform fmt -check && terraform validate

# 2) Confirm LocalStack itself is healthy (i.e., the bug isn't LocalStack's fault)
curl -s http://localhost:4566/_localstack/health | jq

# 3) Cross-check with awslocal directly (bypasses your broken provider.tf entirely)
awslocal s3 ls

# 4) If still stuck, get a verbose provider-level trace
TF_LOG=DEBUG terraform apply 2>&1 | grep -i "4567\|cancel\|timeout" | head
```
Because step 2 and 3 succeed (LocalStack is fine, `awslocal` works), you can
conclude the bug is specific to *your Terraform provider configuration* —
which narrows the search straight to the `endpoints {}` block. Grepping the
debug log for the broken port (`4567`) confirms the exact misconfigured value.

## Step 4 — Fix & re-apply

```bash
cp provider.tf.bak provider.tf
rm -rf .terraform .terraform.lock.hcl terraform.tfstate*   # clear the plain-terraform run's state
tflocal init -input=false
tflocal apply -auto-approve
tflocal output   # bucket_name = "ls-tf-demo-005"
```

> ⚠️ Don't run `tflocal test` again right after this `apply` — `terraform
> test` provisions its **own** copy of `aws_s3_bucket.demo` with the same
> `ls-tf-demo-005` name, which will now collide with the bucket you just
> applied manually (`BucketAlreadyExists`). Destroy the manually-applied
> stack first (Step 5), *then* re-run `tflocal test` if you want to confirm
> it passes again.

## Step 5 — Clean up

```bash
tflocal destroy -auto-approve
rm -f provider.tf.bak

# Optional: re-confirm the test suite passes now that no bucket is left applied
tflocal test
```

## Success Criteria
- [ ] `tflocal test` passes on the original, correct `provider.tf`
- [ ] Swapping in `provider.tf.broken-example` reproduces a clear connection error
- [ ] You can state the root cause in one sentence: *wrong port in the S3 endpoint override*
- [ ] After restoring `provider.tf`, both `apply` and `test` succeed again
- [ ] `tflocal destroy` returns the workspace to a clean state

## Troubleshooting reference (from the workshop debugging toolkit)
| Command | What it tells you |
|---|---|
| `tflocal fmt && tflocal validate` | Catches syntax & reference errors before touching any API |
| `tflocal plan -out=tfplan && tflocal show -json tfplan \| jq` | Full diff of what *would* change, machine-readable |
| `curl -s http://localhost:4566/_localstack/health` | Is the LocalStack API edge actually up? |
| `awslocal <service> ...` | Cross-check state against reality, independent of Terraform |
| `TF_LOG=DEBUG tflocal apply` | Verbose provider trace — shows the exact URL/port every API call used |

## Next Steps
Lab 6 takes this exact validate → plan → apply discipline and automates it
in a GitHub Actions pipeline, so plan output is reviewed on every PR and
apply only runs after merge to `main`.
