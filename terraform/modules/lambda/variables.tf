variable "project" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)"
  type        = string
}

variable "sqs_queue_arn" {
  description = "ARN of the SQS queue the processor Lambda consumes from"
  type        = string
}

variable "sns_topic_arn" {
  description = "ARN of the SNS topic the processor Lambda publishes to and the validator Lambda subscribes to"
  type        = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table the validator Lambda writes to"
  type        = string
}

variable "dynamodb_table_arn" {
  description = "ARN of the DynamoDB table the validator Lambda writes to"
  type        = string
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket the validator Lambda archives events to"
  type        = string
}

variable "s3_bucket_arn" {
  description = "ARN of the S3 bucket the validator Lambda archives events to"
  type        = string
}

variable "tags" {
  description = "Common tags to apply to resources"
  type        = map(string)
  default     = {}
}
