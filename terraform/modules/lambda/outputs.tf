output "processor_function_name" {
  description = "Name of the processor Lambda function"
  value       = aws_lambda_function.processor.function_name
}

output "validator_function_name" {
  description = "Name of the validator Lambda function"
  value       = aws_lambda_function.validator.function_name
}

output "processor_function_arn" {
  description = "ARN of the processor Lambda function"
  value       = aws_lambda_function.processor.arn
}

output "validator_function_arn" {
  description = "ARN of the validator Lambda function"
  value       = aws_lambda_function.validator.arn
}
