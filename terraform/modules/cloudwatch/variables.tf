variable "project" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)"
  type        = string
}

variable "aws_region" {
  description = "AWS region resources are deployed in"
  type        = string
}

variable "alarm_email" {
  description = "Email address to subscribe to the alarm topic"
  type        = string
}

variable "processor_function_name" {
  description = "Name of the processor Lambda function"
  type        = string
}

variable "validator_function_name" {
  description = "Name of the validator Lambda function"
  type        = string
}

variable "sqs_queue_name" {
  description = "Name of the SQS queue"
  type        = string
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table"
  type        = string
}

variable "tags" {
  description = "Common tags to apply to resources"
  type        = map(string)
  default     = {}
}
