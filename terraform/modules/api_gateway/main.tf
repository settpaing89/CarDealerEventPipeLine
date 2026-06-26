data "aws_caller_identity" "current" {}

# ---------------------------------------------------------------------------
# IAM role allowing API Gateway to send messages directly to SQS
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "apigateway_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["apigateway.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "apigateway_sqs" {
  name               = "${var.project}-${var.environment}-apigw-sqs-role"
  assume_role_policy = data.aws_iam_policy_document.apigateway_assume_role.json

  tags = var.tags
}

data "aws_iam_policy_document" "apigateway_sqs_send" {
  statement {
    effect    = "Allow"
    actions   = ["sqs:SendMessage"]
    resources = [var.sqs_queue_arn]
  }
}

resource "aws_iam_role_policy" "apigateway_sqs_send" {
  name   = "${var.project}-${var.environment}-apigw-sqs-send"
  role   = aws_iam_role.apigateway_sqs.id
  policy = data.aws_iam_policy_document.apigateway_sqs_send.json
}

# ---------------------------------------------------------------------------
# REST API
# ---------------------------------------------------------------------------

resource "aws_api_gateway_rest_api" "this" {
  name = "${var.project}-${var.environment}-api"

  tags = var.tags
}

resource "aws_api_gateway_resource" "events" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  parent_id   = aws_api_gateway_rest_api.this.root_resource_id
  path_part   = "events"
}

# ---------------------------------------------------------------------------
# Request validation model (JSON schema)
# ---------------------------------------------------------------------------

resource "aws_api_gateway_model" "sale_event" {
  rest_api_id  = aws_api_gateway_rest_api.this.id
  name         = "SaleEventModel"
  content_type = "application/json"

  schema = jsonencode({
    "$schema" = "http://json-schema.org/draft-04/schema#"
    title     = "SaleEventModel"
    type      = "object"
    required  = ["dealer_id", "vehicle_id", "sale_price", "currency"]
    properties = {
      dealer_id  = { type = "string" }
      vehicle_id = { type = "string" }
      sale_price = { type = "number" }
      currency = {
        type = "string"
        enum = ["SGD", "THB", "USD", "CAD"]
      }
    }
  })
}

resource "aws_api_gateway_request_validator" "body" {
  name                        = "${var.project}-${var.environment}-validate-body"
  rest_api_id                 = aws_api_gateway_rest_api.this.id
  validate_request_body       = true
  validate_request_parameters = false
}

# ---------------------------------------------------------------------------
# POST /events -> SQS (direct AWS integration, no Lambda)
# ---------------------------------------------------------------------------

resource "aws_api_gateway_method" "post_events" {
  rest_api_id   = aws_api_gateway_rest_api.this.id
  resource_id   = aws_api_gateway_resource.events.id
  http_method   = "POST"
  authorization = "NONE"

  request_validator_id = aws_api_gateway_request_validator.body.id

  request_models = {
    "application/json" = aws_api_gateway_model.sale_event.name
  }
}

resource "aws_api_gateway_integration" "post_events" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  resource_id = aws_api_gateway_resource.events.id
  http_method = aws_api_gateway_method.post_events.http_method

  type                    = "AWS"
  integration_http_method = "POST"
  uri                     = "arn:aws:apigateway:${var.aws_region}:sqs:path/${data.aws_caller_identity.current.account_id}/${var.sqs_queue_name}"
  credentials             = aws_iam_role.apigateway_sqs.arn

  request_parameters = {
    "integration.request.header.Content-Type" = "'application/x-www-form-urlencoded'"
  }

  request_templates = {
    "application/json" = "Action=SendMessage&MessageBody=$util.urlEncode($input.body)"
  }
}

resource "aws_api_gateway_method_response" "post_events_200" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  resource_id = aws_api_gateway_resource.events.id
  http_method = aws_api_gateway_method.post_events.http_method
  status_code = "200"
}

resource "aws_api_gateway_integration_response" "post_events_200" {
  rest_api_id = aws_api_gateway_rest_api.this.id
  resource_id = aws_api_gateway_resource.events.id
  http_method = aws_api_gateway_method.post_events.http_method
  status_code = aws_api_gateway_method_response.post_events_200.status_code

  depends_on = [aws_api_gateway_integration.post_events]
}

# ---------------------------------------------------------------------------
# Deployment + stage
# ---------------------------------------------------------------------------

resource "aws_api_gateway_deployment" "this" {
  rest_api_id = aws_api_gateway_rest_api.this.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.events.id,
      aws_api_gateway_method.post_events.id,
      aws_api_gateway_integration.post_events.id,
      aws_api_gateway_integration_response.post_events_200.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "this" {
  rest_api_id   = aws_api_gateway_rest_api.this.id
  deployment_id = aws_api_gateway_deployment.this.id
  stage_name    = var.environment

  tags = var.tags
}
