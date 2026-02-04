# =============================================================================
# CLOUDWATCH.TF - Monitoring and Alarms
# =============================================================================
# CloudWatch provides monitoring, logging, and alerting for AWS resources.
#
# KEY CONCEPTS:
# 1. Metrics: Numerical data points (CPU usage, queue depth, etc.)
# 2. Alarms: Trigger actions when metrics cross thresholds
# 3. Log Groups: Containers for log streams
# 4. Dashboards: Visual overview of metrics
#
# USE CASES:
# - Alert when queue has too many messages
# - Alert when Lambda errors increase
# - Monitor API latency
#
# FREE TIER: 10 custom metrics, 10 alarms, 5 GB log ingestion
# =============================================================================

# -----------------------------------------------------------------------------
# Queue Depth Alarm
# -----------------------------------------------------------------------------
# Alert when too many messages are sitting in the queue (not being processed)

resource "aws_cloudwatch_metric_alarm" "queue_depth" {
  alarm_name          = "${local.resource_prefix}-queue-depth-high"
  alarm_description   = "Alert when SQS queue has too many unprocessed messages"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2        # Must breach for 2 evaluation periods
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 300      # 5 minutes
  statistic           = "Average"
  threshold           = 100      # Alert if more than 100 messages
  treat_missing_data  = "notBreaching"

  dimensions = {
    QueueName = aws_sqs_queue.task_queue.name
  }

  # Action: Send to SNS topic
  alarm_actions = [aws_sns_topic.notifications.arn]
  ok_actions    = [aws_sns_topic.notifications.arn]

  tags = {
    Name = "${local.resource_prefix}-queue-depth-alarm"
  }
}

# -----------------------------------------------------------------------------
# DLQ Alarm
# -----------------------------------------------------------------------------
# Alert when messages are going to the Dead Letter Queue (processing failures)

resource "aws_cloudwatch_metric_alarm" "dlq_messages" {
  alarm_name          = "${local.resource_prefix}-dlq-has-messages"
  alarm_description   = "Alert when Dead Letter Queue has messages (processing failures)"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 300
  statistic           = "Sum"
  threshold           = 0        # Alert on ANY failed message
  treat_missing_data  = "notBreaching"

  dimensions = {
    QueueName = aws_sqs_queue.dlq.name
  }

  alarm_actions = [aws_sns_topic.notifications.arn]

  tags = {
    Name = "${local.resource_prefix}-dlq-alarm"
  }
}

# -----------------------------------------------------------------------------
# Lambda Error Alarm
# -----------------------------------------------------------------------------
# Alert when Lambda functions are throwing errors

resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${local.resource_prefix}-lambda-errors"
  alarm_description   = "Alert when Lambda functions have errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = 5        # Alert if more than 5 errors in 5 minutes
  treat_missing_data  = "notBreaching"

  dimensions = {
    FunctionName = aws_lambda_function.consumer.function_name
  }

  alarm_actions = [aws_sns_topic.notifications.arn]

  tags = {
    Name = "${local.resource_prefix}-lambda-errors-alarm"
  }
}

# -----------------------------------------------------------------------------
# API Gateway Latency Alarm
# -----------------------------------------------------------------------------
# Alert when API response time is too slow

resource "aws_cloudwatch_metric_alarm" "api_latency" {
  alarm_name          = "${local.resource_prefix}-api-latency-high"
  alarm_description   = "Alert when API Gateway latency is too high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "Latency"
  namespace           = "AWS/ApiGateway"
  period              = 300
  extended_statistic  = "p95"    # 95th percentile latency
  threshold           = 3000     # 3 seconds
  treat_missing_data  = "notBreaching"

  dimensions = {
    ApiId = aws_apigatewayv2_api.main.id
  }

  alarm_actions = [aws_sns_topic.notifications.arn]

  tags = {
    Name = "${local.resource_prefix}-api-latency-alarm"
  }
}
