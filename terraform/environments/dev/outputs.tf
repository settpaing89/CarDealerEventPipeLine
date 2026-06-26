output "api_gateway_url" {
  description = "Invoke URL for the POST /events endpoint"
  value       = module.api_gateway.api_url
}

output "sqs_queue_url" {
  description = "URL of the main SQS queue"
  value       = module.sqs.queue_url
}

output "dynamodb_table_name" {
  description = "Name of the sale_events DynamoDB table"
  value       = module.dynamodb.table_name
}

output "s3_bucket_name" {
  description = "Name of the events archive S3 bucket"
  value       = module.s3.bucket_name
}

output "cloudwatch_dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value       = module.cloudwatch.dashboard_url
}
