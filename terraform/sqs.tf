# =============================================================================
# SQS.TF - Simple Queue Service Configuration
# =============================================================================
# SQS is AWS's fully managed message queuing service.
# 
# KEY CONCEPTS:
# 1. Standard Queue: At-least-once delivery, best-effort ordering
# 2. FIFO Queue: Exactly-once, strict ordering (more expensive)
# 3. Dead Letter Queue (DLQ): Catches messages that fail processing
# 4. Visibility Timeout: Time a message is "hidden" while being processed
#
# WHY USE SQS?
# - Decouples services (producer doesn't wait for consumer)
# - Handles traffic spikes (queue absorbs the load)
# - Enables retry logic (failed messages can be retried)
# - Provides durability (messages are stored until processed)
#
# FREE TIER: 1 million requests/month
# =============================================================================

# -----------------------------------------------------------------------------
# Dead Letter Queue (DLQ)
# -----------------------------------------------------------------------------
# Messages that fail processing multiple times go here for analysis
# IMPORTANT: Create DLQ first because main queue references it

resource "aws_sqs_queue" "dlq" {
  name = "${local.resource_prefix}-dlq"

  # How long messages stay in DLQ before being deleted
  message_retention_seconds = 1209600  # 14 days (max allowed)

  # Tags for identification
  tags = {
    Name        = "${local.resource_prefix}-dlq"
    Description = "Dead Letter Queue for failed task messages"
  }
}

# -----------------------------------------------------------------------------
# Main Task Queue
# -----------------------------------------------------------------------------
# This is where tasks are queued for processing

resource "aws_sqs_queue" "task_queue" {
  name = "${local.resource_prefix}-queue"

  # Visibility Timeout
  # When a consumer receives a message, it becomes "invisible" for this duration
  # If processing completes, message is deleted; if not, it becomes visible again
  # MUST be >= Lambda timeout to prevent duplicate processing
  visibility_timeout_seconds = var.sqs_visibility_timeout

  # Message Retention Period
  # How long messages stay in queue if not processed
  message_retention_seconds = var.sqs_message_retention

  # Delay Seconds
  # How long to delay delivery of new messages (0 = immediate)
  delay_seconds = 0

  # Maximum Message Size
  # Messages can be up to 256 KB
  max_message_size = 262144

  # Receive Message Wait Time
  # Long polling: wait up to 20 seconds for messages (reduces API calls)
  receive_wait_time_seconds = 20

  # Dead Letter Queue configuration
  # After max_receive_count failed attempts, message goes to DLQ
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq.arn
    maxReceiveCount     = var.sqs_max_receive_count
  })

  tags = {
    Name        = "${local.resource_prefix}-queue"
    Description = "Main task queue for processing"
  }
}

# -----------------------------------------------------------------------------
# SQS Queue Policy (Optional - for cross-account access)
# -----------------------------------------------------------------------------
# This policy allows our Lambda functions to access the queue
# Note: The Lambda IAM policy already grants access, but this is good practice

resource "aws_sqs_queue_policy" "task_queue_policy" {
  queue_url = aws_sqs_queue.task_queue.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowLambdaAccess"
        Effect    = "Allow"
        Principal = {
          AWS = aws_iam_role.lambda_role.arn
        }
        Action = [
          "sqs:SendMessage",
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes"
        ]
        Resource = aws_sqs_queue.task_queue.arn
      }
    ]
  })
}
