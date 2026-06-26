output "bucket_name" {
  description = "Name of the events archive bucket"
  value       = aws_s3_bucket.events.id
}

output "bucket_arn" {
  description = "ARN of the events archive bucket"
  value       = aws_s3_bucket.events.arn
}

output "athena_results_bucket" {
  description = "Name of the Athena query results bucket"
  value       = aws_s3_bucket.athena_results.id
}
