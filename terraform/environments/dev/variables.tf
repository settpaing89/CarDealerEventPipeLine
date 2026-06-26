variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "ap-southeast-1"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "dev"
}

variable "project" {
  description = "Project name used for resource naming and tagging"
  type        = string
  default     = "keyloop-pipeline"
}

variable "alarm_email" {
  description = "Email address to subscribe to CloudWatch alarm notifications"
  type        = string
}
