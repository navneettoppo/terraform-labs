# One run/assert block: apply the stack, then verify the bucket name output.
run "creates_bucket_with_expected_name" {
  command = apply

  assert {
    condition     = output.bucket_name == "ls-tf-demo-005"
    error_message = "Expected bucket_name output to equal 'ls-tf-demo-005'"
  }
}
