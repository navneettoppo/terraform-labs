#!/usr/bin/env bash
# Zips the Lambda source into build/handler.zip, as referenced by main.tf.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
rm -f build/handler.zip
(cd modules/lambda-fn/src && zip -q -r ../../../build/handler.zip handler.py)
echo "Built build/handler.zip"
