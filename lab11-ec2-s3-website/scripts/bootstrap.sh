#!/usr/bin/env bash
# Bootstrap the remote-state backend in LocalStack.
#
# Creates the S3 bucket that stores terraform.tfstate and the DynamoDB table
# used for state locking. Safe to re-run (ignores "already exists" errors).
#
# Requires: awslocal (pip install awscli-local) and a running LocalStack.
set -euo pipefail

STATE_BUCKET="${STATE_BUCKET:-ls-tf-state}"
LOCK_TABLE="${LOCK_TABLE:-ls-tf-locks}"
REGION="${AWS_DEFAULT_REGION:-us-east-1}"

echo "==> Creating state bucket: ${STATE_BUCKET}"
awslocal s3 mb "s3://${STATE_BUCKET}" --region "${REGION}" 2>/dev/null || \
  echo "    bucket already exists, skipping"

echo "==> Enabling versioning on the state bucket"
awslocal s3api put-bucket-versioning \
  --bucket "${STATE_BUCKET}" \
  --versioning-configuration Status=Enabled

echo "==> Creating lock table: ${LOCK_TABLE}"
awslocal dynamodb create-table \
  --table-name "${LOCK_TABLE}" \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region "${REGION}" 2>/dev/null || \
  echo "    table already exists, skipping"

echo "==> Backend is ready. Now run: terraform init"
