# =============================================================================
# IAM.TF - Identity and Access Management
# =============================================================================
# IAM defines WHO can do WHAT on WHICH resources.
# 
# TERRAFORM CONCEPT: Data Sources vs Resources
# - Resources CREATE things (aws_iam_role)
# - Data Sources READ existing things (data.aws_iam_policy_document)
#
# SECURITY BEST PRACTICE: Least Privilege
# - Each Lambda gets ONLY the permissions it needs
# - Never use wildcard (*) permissions in production
# =============================================================================

# -----------------------------------------------------------------------------
# Lambda Execution Role
# -----------------------------------------------------------------------------
# This role allows Lambda functions to assume it (trust relationship)

# Trust policy - WHO can assume this role
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    sid     = "LambdaAssumeRole"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# Create the IAM role for Lambda
resource "aws_iam_role" "lambda_role" {
  name               = "${local.resource_prefix}-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
  description        = "IAM role for Lambda functions in task queue system"
}

# -----------------------------------------------------------------------------
# Lambda Permissions Policy
# -----------------------------------------------------------------------------
# WHAT the Lambda functions can do

data "aws_iam_policy_document" "lambda_permissions" {
  # CloudWatch Logs - Required for Lambda to write logs
  statement {
    sid    = "CloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]
    resources = ["arn:aws:logs:${var.aws_region}:*:*"]
  }

  # SQS Permissions - Send and receive messages
  statement {
    sid    = "SQSPermissions"
    effect = "Allow"
    actions = [
      "sqs:SendMessage",
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:GetQueueUrl"
    ]
    resources = [
      aws_sqs_queue.task_queue.arn,
      aws_sqs_queue.dlq.arn
    ]
  }

  # DynamoDB Permissions - CRUD operations on tasks table
  statement {
    sid    = "DynamoDBPermissions"
    effect = "Allow"
    actions = [
      "dynamodb:PutItem",
      "dynamodb:GetItem",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
      "dynamodb:Query",
      "dynamodb:Scan"
    ]
    resources = [
      aws_dynamodb_table.tasks.arn,
      "${aws_dynamodb_table.tasks.arn}/index/*"  # Also allow access to indexes
    ]
  }

  # SNS Permissions - Publish notifications
  statement {
    sid    = "SNSPermissions"
    effect = "Allow"
    actions = [
      "sns:Publish"
    ]
    resources = [aws_sns_topic.notifications.arn]
  }
}

# Create the policy
resource "aws_iam_policy" "lambda_policy" {
  name        = "${local.resource_prefix}-lambda-policy"
  description = "Policy for Lambda functions in task queue system"
  policy      = data.aws_iam_policy_document.lambda_permissions.json
}

# Attach the policy to the role
resource "aws_iam_role_policy_attachment" "lambda_policy_attachment" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

# -----------------------------------------------------------------------------
# API Gateway Permissions
# -----------------------------------------------------------------------------
# Allow API Gateway to invoke Lambda functions

resource "aws_lambda_permission" "api_gateway_producer" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.producer.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

resource "aws_lambda_permission" "api_gateway_get_tasks" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.get_tasks.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

# -----------------------------------------------------------------------------
# EventBridge Permissions
# -----------------------------------------------------------------------------
# Allow EventBridge to invoke the reporter Lambda

resource "aws_lambda_permission" "eventbridge_reporter" {
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.reporter.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_report.arn
}
