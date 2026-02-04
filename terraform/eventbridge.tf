# =============================================================================
# EVENTBRIDGE.TF - Event Scheduling and Routing
# =============================================================================
# EventBridge (formerly CloudWatch Events) is AWS's serverless event bus.
#
# KEY CONCEPTS:
# 1. Event Bus: Receives events from various sources
# 2. Rules: Define which events trigger which targets
# 3. Targets: What to invoke when a rule matches (Lambda, SQS, etc.)
# 4. Schedules: Cron expressions for time-based triggers
#
# USE CASES:
# - Schedule Lambda functions (cron jobs)
# - React to AWS service events (S3 uploads, EC2 state changes)
# - Route events between microservices
#
# FREE TIER: 14 million invocations/month
# =============================================================================

# -----------------------------------------------------------------------------
# Daily Report Schedule
# -----------------------------------------------------------------------------
# Triggers the reporter Lambda every day to generate statistics

resource "aws_cloudwatch_event_rule" "daily_report" {
  name                = "${local.resource_prefix}-daily-report"
  description         = "Triggers daily task statistics report"
  schedule_expression = var.report_schedule

  # State: ENABLED or DISABLED
  state = "ENABLED"

  tags = {
    Name        = "${local.resource_prefix}-daily-report"
    Description = "Daily report schedule for task statistics"
  }
}

# Connect the rule to the Lambda function (target)
resource "aws_cloudwatch_event_target" "daily_report_target" {
  rule      = aws_cloudwatch_event_rule.daily_report.name
  target_id = "DailyReportLambda"
  arn       = aws_lambda_function.reporter.arn

  # Optional: Input to pass to the Lambda function
  input = jsonencode({
    action     = "generate_daily_report"
    source     = "EventBridge"
    scheduleId = aws_cloudwatch_event_rule.daily_report.id
  })
}

# -----------------------------------------------------------------------------
# Queue Monitoring Rule (Bonus Feature)
# -----------------------------------------------------------------------------
# Triggers when queue depth exceeds threshold (using custom events)
# This demonstrates event pattern matching

resource "aws_cloudwatch_event_rule" "queue_alert" {
  name        = "${local.resource_prefix}-queue-alert"
  description = "Alert when queue has unprocessed messages"

  # This pattern matches CloudWatch alarm state changes
  event_pattern = jsonencode({
    source      = ["aws.cloudwatch"]
    detail-type = ["CloudWatch Alarm State Change"]
    detail = {
      alarmName = [aws_cloudwatch_metric_alarm.queue_depth.alarm_name]
      state = {
        value = ["ALARM"]
      }
    }
  })

  tags = {
    Name        = "${local.resource_prefix}-queue-alert"
    Description = "Alert rule for high queue depth"
  }
}

# Send queue alerts to SNS
resource "aws_cloudwatch_event_target" "queue_alert_sns" {
  rule      = aws_cloudwatch_event_rule.queue_alert.name
  target_id = "QueueAlertSNS"
  arn       = aws_sns_topic.notifications.arn

  input_transformer {
    input_paths = {
      alarm = "$.detail.alarmName"
      state = "$.detail.state.value"
    }
    input_template = "\"ALERT: Queue alarm <alarm> is now in <state> state. Check your task processing system.\""
  }
}

# Allow EventBridge to publish to SNS
resource "aws_sns_topic_policy" "eventbridge_to_sns" {
  arn = aws_sns_topic.notifications.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowEventBridgePublish"
        Effect    = "Allow"
        Principal = {
          Service = "events.amazonaws.com"
        }
        Action   = "sns:Publish"
        Resource = aws_sns_topic.notifications.arn
      },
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
