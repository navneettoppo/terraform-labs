# Lab 4 — Multi-Service Stack (S3 + SQS + Lambda)

| | |
|---|---|
| **Duration** | 40 minutes |
| **Difficulty** | Intermediate |
| **Format** | Guided Lab |
| **Module** | 5 · Modules & Multi-Service Composition |

## Overview

This is the "real infrastructure" lab. Instead of one flat resource, you'll
compose **three reusable modules** — S3, SQS, Lambda — into an event-driven
stack, all wired together from a single root `main.tf`. This mirrors how
production Terraform repos are actually organized: small, focused modules
with a clear input/output contract, composed by a root module.

## Architecture

```
┌─────────────┐      put object       ┌──────────────┐
│  S3 Bucket   │ ───────────────────▶ │  (not wired    │
│ (module.bucket)│                     │   to SQS in   │
└─────────────┘                       │   this lab)    │
                                        └──────────────┘

┌─────────────┐   send-message   ┌──────────────────────┐   event source    ┌───────────────┐
│  SQS Queue   │ ───────────────▶│ aws_lambda_event_     │──────mapping─────▶│ Lambda Function│
│(module.queue)│                  │ source_mapping.trigger │                   │(module.lambda) │
└─────────────┘                  └──────────────────────┘                   └───────────────┘
```

The S3 bucket is provisioned as a standalone storage layer (the deck notes
it as an available *event source*, e.g. for S3 -> Lambda notifications you
could add later); the SQS -> Lambda path is the one actually wired up via
`aws_lambda_event_source_mapping` in this lab.

## Learning Objectives
- Scaffold reusable modules for S3, SQS, Lambda with their own `variables.tf`/`outputs.tf`
- Wire modules together in a root `main.tf` (module outputs -> other module inputs)
- Apply the whole stack, then trigger the Lambda via a real SQS message
- Inspect logs and outputs to confirm the event actually flowed end-to-end

## Directory Structure
```
lab04-multi-service-stack/
├── provider.tf          # LocalStack endpoints: s3, sqs, lambda, iam, sts
├── main.tf              # Root: composes modules + the SQS->Lambda wiring
├── variables.tf         # bucket_name, queue_name, function_name
├── outputs.tf           # Surfaces every module's key outputs
├── build_lambda.sh       # Zips modules/lambda-fn/src/handler.py -> build/handler.zip
└── modules/
    ├── s3-bucket/       main.tf · variables.tf · outputs.tf
    ├── sqs-queue/       main.tf · variables.tf · outputs.tf
    └── lambda-fn/       main.tf · variables.tf · outputs.tf · src/handler.py
        (main.tf also creates the IAM execution role + SQS execution policy attachment)
```

### Module contract (input variables in, outputs out)
| Module | Inputs | Outputs |
|---|---|---|
| `s3-bucket` | `bucket_name` | `name`, `arn` |
| `sqs-queue` | `queue_name` | `url`, `arn` |
| `lambda-fn` | `function_name`, `handler_zip`, `sqs_arn` | `arn`, `name` |

The root `main.tf` wires them together purely through these outputs —
e.g. `module.lambda.sqs_arn = module.queue.arn` and the top-level
`aws_lambda_event_source_mapping` uses both `module.queue.arn` and
`module.lambda.arn`.

## Step 1 — Package the Lambda handler

Terraform can't deploy Python source directly — it needs a zip:

```bash
cd lab04-multi-service-stack
./build_lambda.sh
# -> "Built build/handler.zip"
```
`handler.py` is intentionally simple — it just logs each SQS record body and
returns `200`. Feel free to extend it once the plumbing works.

## Step 2 — Apply the full stack

```bash
tflocal init
tflocal apply -auto-approve
```
Watch the order Terraform creates resources in — it will create
`module.bucket`, `module.queue`, and the Lambda's IAM role/function roughly
in parallel (no dependency between them), then create
`aws_lambda_event_source_mapping.trigger` last, since it depends on both
`module.queue.arn` and `module.lambda.arn`.

## Step 3 — Verify each service exists independently

```bash
awslocal s3 ls
awslocal sqs list-queues
awslocal lambda list-functions
```

## Step 4 — Send a real test message and watch it flow through

```bash
QURL=$(awslocal sqs list-queues --query 'QueueUrls[0]' --output text)

awslocal sqs send-message \
  --queue-url "$QURL" \
  --message-body 'hello-from-workshop'
```

## Step 5 — Confirm Lambda processed it

```bash
awslocal logs describe-log-groups
# find the /aws/lambda/<function_name> group, then:
awslocal logs tail /aws/lambda/ls-tf-demo-fn --follow
# or, without --follow support:
awslocal logs describe-log-streams --log-group-name /aws/lambda/ls-tf-demo-fn
```
You should see a line like `Processed message: hello-from-workshop` in the
log output — proof the SQS -> Lambda event source mapping actually fired.

```bash
tflocal output   # bucket_name, bucket_arn, queue_url, queue_arn, lambda_arn
```

## Success Criteria
- [ ] `tflocal apply` creates all three services (S3, SQS, Lambda) plus the IAM role and event source mapping
- [ ] `awslocal sqs send-message` succeeds
- [ ] Lambda's log group shows the message was processed
- [ ] `tflocal output` correctly reflects each resource's ARN

## Troubleshooting
| Symptom | Likely Cause | Fix |
|---|---|---|
| `apply` fails on `aws_lambda_function.this` with "cannot find zip" | Forgot to run `./build_lambda.sh` first | Run the build script, then re-`apply` |
| Message sent but no log entries appear | Event source mapping not yet "enabled"/propagated in LocalStack | Wait a few seconds and re-check; confirm with `awslocal lambda list-event-source-mappings` |
| `AccessDenied` style errors on Lambda invoke | Real AWS IAM is picky; LocalStack is lenient but a malformed `assume_role_policy` JSON can still fail | Double check `modules/lambda-fn/main.tf`'s `jsonencode()` block is unmodified |
| Changing `handler.py` doesn't seem to redeploy | `source_code_hash` didn't change because you forgot to re-run `build_lambda.sh` | Rebuild the zip before re-`apply`ing |

## Cleanup
```bash
tflocal destroy -auto-approve
rm -rf build/
```

## Next Steps
Lab 5 uses a stack shaped like this one (single S3 bucket, simplified) to
practice `terraform test`, intentional failure diagnosis, and safe
`destroy` cleanup. Lab 6 shows how to run this exact lifecycle
(`init`/`plan`/`apply`) automatically from GitHub Actions instead of your
terminal.
