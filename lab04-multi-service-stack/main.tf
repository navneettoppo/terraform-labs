module "bucket" {
  source      = "./modules/s3-bucket"
  bucket_name = var.bucket_name
}

module "queue" {
  source     = "./modules/sqs-queue"
  queue_name = var.queue_name
}

module "lambda" {
  source        = "./modules/lambda-fn"
  function_name = var.function_name
  handler_zip   = "${path.module}/build/handler.zip"
  sqs_arn       = module.queue.arn
}

# Wire SQS -> Lambda
resource "aws_lambda_event_source_mapping" "trigger" {
  event_source_arn = module.queue.arn
  function_name    = module.lambda.arn
  batch_size       = 1
}
