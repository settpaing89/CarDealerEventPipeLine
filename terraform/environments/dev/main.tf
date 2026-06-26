terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }

  backend "s3" {
    bucket         = "keyloop-pipeline-tfstate-dev"
    key            = "dev/terraform.tfstate"
    region         = "ap-southeast-1"
    encrypt        = true
    dynamodb_table = "keyloop-pipeline-tfstate-lock"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

locals {
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

module "sqs" {
  source = "../../modules/sqs"

  project     = var.project
  environment = var.environment
  tags        = local.tags
}

module "s3" {
  source = "../../modules/s3"

  project     = var.project
  environment = var.environment
  tags        = local.tags
}

module "sns" {
  source = "../../modules/sns"

  project     = var.project
  environment = var.environment
  tags        = local.tags
}

module "dynamodb" {
  source = "../../modules/dynamodb"

  project     = var.project
  environment = var.environment
  tags        = local.tags
}

module "lambda" {
  source = "../../modules/lambda"

  project     = var.project
  environment = var.environment

  sqs_queue_arn       = module.sqs.queue_arn
  sns_topic_arn       = module.sns.topic_arn
  dynamodb_table_name = module.dynamodb.table_name
  dynamodb_table_arn  = module.dynamodb.table_arn
  s3_bucket_name      = module.s3.bucket_name
  s3_bucket_arn       = module.s3.bucket_arn

  tags = local.tags
}

module "api_gateway" {
  source = "../../modules/api_gateway"

  project     = var.project
  environment = var.environment
  aws_region  = var.aws_region

  sqs_queue_arn  = module.sqs.queue_arn
  sqs_queue_name = module.sqs.queue_name

  tags = local.tags
}

module "cloudwatch" {
  source = "../../modules/cloudwatch"

  project     = var.project
  environment = var.environment
  aws_region  = var.aws_region
  alarm_email = var.alarm_email

  processor_function_name = module.lambda.processor_function_name
  validator_function_name = module.lambda.validator_function_name
  sqs_queue_name          = module.sqs.queue_name
  dynamodb_table_name     = module.dynamodb.table_name

  tags = local.tags
}
