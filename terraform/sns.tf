# =============================================================================
# SNS.TF - Simple Notification Service Configuration
# =============================================================================
# SNS is AWS's pub/sub messaging service for notifications.
#
# KEY CONCEPTS:
# 1. Topic: A channel for publishing messages
# 2. Subscription: Who receives messages from a topic
# 3. Protocols: Email, SMS, HTTP, Lambda, SQS, etc.
#
# USE CASES:
# - Send email notifications when tasks complete
# - Fan-out: One message triggers multiple actions
# - Mobile push notifications
#
# FREE TIER: 1 million publishes, 100k HTTP, 1k emails
# =============================================================================

# -----------------------------------------------------------------------------
# Notification Topic
# -----------------------------------------------------------------------------
# Lambda functions publish to this topic when tasks complete

resource "aws_sns_topic" "notifications" {
  name = "${local.resource_prefix}-notifications"

  # Display name (shown in email "From" field)
  display_name = "Task Queue Notifications"

  tags = {
    Name        = "${local.resource_prefix}-notifications"
    Description = "Notifications for task processing events"
  }
}

# -----------------------------------------------------------------------------
# Email Subscription (Optional)
# -----------------------------------------------------------------------------
# If notification_email is provided, subscribe it to the topic
# NOTE: Email subscriptions require manual confirmation!

resource "aws_sns_topic_subscription" "email" {
  count     = var.notification_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.notifications.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

# -----------------------------------------------------------------------------
# SNS Topic Policy
# -----------------------------------------------------------------------------
# Defines who can publish to this topic

resource "aws_sns_topic_policy" "notifications_policy" {
  arn = aws_sns_topic.notifications.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowLambdaPublish"
        Effect    = "Allow"
        Principal = {
          AWS = aws_iam_role.lambda_role.arn
        }
        Action   = "sns:Publish"
        Resource = aws_sns_topic.notifications.arn
      }
    ]
  })
}
