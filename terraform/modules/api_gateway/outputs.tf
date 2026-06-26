output "api_url" {
  description = "Invoke URL for the POST /events endpoint"
  value       = "${aws_api_gateway_stage.this.invoke_url}/events"
}

output "api_id" {
  description = "ID of the REST API"
  value       = aws_api_gateway_rest_api.this.id
}
