output "topic_arn" {
  description = "ARN of the sale events SNS topic"
  value       = aws_sns_topic.events.arn
}

output "topic_name" {
  description = "Name of the sale events SNS topic"
  value       = aws_sns_topic.events.name
}
