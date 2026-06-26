resource "aws_sns_topic" "events" {
  name = "${var.project}-${var.environment}-sale-events"

  tags = var.tags
}
