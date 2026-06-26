resource "aws_dynamodb_table" "sale_events" {
  name         = "sale_events"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "dealer_id"
  range_key    = "event_id"

  attribute {
    name = "dealer_id"
    type = "S"
  }

  attribute {
    name = "event_id"
    type = "S"
  }

  attribute {
    name = "created_at"
    type = "S"
  }

  global_secondary_index {
    name            = "created_at-index"
    hash_key        = "event_id"
    range_key       = "created_at"
    projection_type = "ALL"
  }

  point_in_time_recovery {
    enabled = true
  }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  tags = var.tags
}
