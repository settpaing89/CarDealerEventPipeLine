variable "project" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Deployment environment (e.g. dev, staging, prod)"
  type        = string
}

variable "sqs_queue_arn" {
  description = "ARN of the SQS queue events are forwarded to"
  type        = string
}

variable "sqs_queue_name" {
  description = "Name of the SQS queue events are forwarded to"
  type        = string
}

variable "aws_region" {
  description = "AWS region the API and queue are deployed in"
  type        = string
}

variable "tags" {
  description = "Common tags to apply to resources"
  type        = map(string)
  default     = {}
}
