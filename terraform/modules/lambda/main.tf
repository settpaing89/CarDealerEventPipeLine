data "archive_file" "processor" {
  type        = "zip"
  source_dir  = "${path.module}/../../../src/processor"
  output_path = "${path.module}/builds/processor.zip"
  excludes    = ["node_modules"]
}

data "archive_file" "validator" {
  type        = "zip"
  source_dir  = "${path.module}/../../../src/validator"
  output_path = "${path.module}/builds/validator.zip"
  excludes    = ["node_modules"]
}

locals {
  processor_function_name = "${var.project}-${var.environment}-processor"
  validator_function_name = "${var.project}-${var.environment}-validator"
}

# ---------------------------------------------------------------------------
# IAM role shared by both Lambda functions
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = "${var.project}-${var.environment}-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json

  tags = var.tags
}

data "aws_iam_policy_document" "lambda_policy" {
  statement {
    sid       = "SQSConsume"
    effect    = "Allow"
    actions   = ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"]
    resources = [var.sqs_queue_arn]
  }

  statement {
    sid       = "SNSPublish"
    effect    = "Allow"
    actions   = ["sns:Publish"]
    resources = [var.sns_topic_arn]
  }

  statement {
    sid     = "DynamoDBAccess"
    effect  = "Allow"
    actions = ["dynamodb:PutItem", "dynamodb:GetItem", "dynamodb:UpdateItem", "dynamodb:Query"]
    resources = [
      var.dynamodb_table_arn,
      "${var.dynamodb_table_arn}/index/*",
    ]
  }

  statement {
    sid       = "S3Archive"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${var.s3_bucket_arn}/*"]
  }

  statement {
    sid       = "Logging"
    effect    = "Allow"
    actions   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["arn:aws:logs:*:*:*"]
  }
}

resource "aws_iam_role_policy" "lambda" {
  name   = "${var.project}-${var.environment}-lambda-policy"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.lambda_policy.json
}

# ---------------------------------------------------------------------------
# CloudWatch log groups
# ---------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "processor" {
  name              = "/aws/lambda/${local.processor_function_name}"
  retention_in_days = 7

  tags = var.tags
}

resource "aws_cloudwatch_log_group" "validator" {
  name              = "/aws/lambda/${local.validator_function_name}"
  retention_in_days = 7

  tags = var.tags
}

# ---------------------------------------------------------------------------
# Processor Lambda (SQS -> SNS)
# ---------------------------------------------------------------------------

resource "aws_lambda_function" "processor" {
  function_name = local.processor_function_name
  role          = aws_iam_role.lambda.arn
  handler       = "index.handler"
  runtime       = "nodejs20.x"
  memory_size   = 128
  timeout       = 30

  filename         = data.archive_file.processor.output_path
  source_code_hash = data.archive_file.processor.output_base64sha256

  environment {
    variables = {
      SNS_TOPIC_ARN = var.sns_topic_arn
      ENVIRONMENT   = var.environment
    }
  }

  depends_on = [aws_cloudwatch_log_group.processor]

  tags = var.tags
}

resource "aws_lambda_event_source_mapping" "processor_sqs" {
  event_source_arn = var.sqs_queue_arn
  function_name    = aws_lambda_function.processor.arn
  batch_size       = 10
}

# ---------------------------------------------------------------------------
# Validator Lambda (SNS -> DynamoDB + S3)
# ---------------------------------------------------------------------------

resource "aws_lambda_function" "validator" {
  function_name = local.validator_function_name
  role          = aws_iam_role.lambda.arn
  handler       = "index.handler"
  runtime       = "nodejs20.x"
  memory_size   = 128
  timeout       = 30

  filename         = data.archive_file.validator.output_path
  source_code_hash = data.archive_file.validator.output_base64sha256

  environment {
    variables = {
      DYNAMODB_TABLE = var.dynamodb_table_name
      S3_BUCKET      = var.s3_bucket_name
      ENVIRONMENT    = var.environment
    }
  }

  depends_on = [aws_cloudwatch_log_group.validator]

  tags = var.tags
}

resource "aws_sns_topic_subscription" "validator" {
  topic_arn = var.sns_topic_arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.validator.arn
}

resource "aws_lambda_permission" "sns_invoke_validator" {
  statement_id  = "AllowSNSInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.validator.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = var.sns_topic_arn
}
