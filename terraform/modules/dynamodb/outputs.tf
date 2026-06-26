output "table_name" {
  description = "Name of the sale_events DynamoDB table"
  value       = aws_dynamodb_table.sale_events.name
}

output "table_arn" {
  description = "ARN of the sale_events DynamoDB table"
  value       = aws_dynamodb_table.sale_events.arn
}
