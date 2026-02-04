# =============================================================================
# LAMBDA.TF - Lambda Functions Configuration
# =============================================================================
# AWS Lambda runs your code without provisioning or managing servers.
#
# KEY CONCEPTS:
# 1. Handler: The function entry point (file.functionName)
# 2. Runtime: Programming language environment
# 3. Trigger: What invokes the function (API Gateway, SQS, EventBridge)
# 4. Environment Variables: Configuration passed to the function
# 5. Event Source Mapping: Connects Lambda to event sources like SQS
#
# FREE TIER: 1 million requests, 400,000 GB-seconds/month
# =============================================================================

# Generate a random suffix for unique S3 bucket names
resource "random_id" "lambda_bucket_suffix" {
  byte_length = 4
}

# -----------------------------------------------------------------------------
# Lambda Deployment Packages
# -----------------------------------------------------------------------------
# TERRAFORM CONCEPT: archive_file data source
# Creates ZIP files from source code directories

# Producer function archive
data "archive_file" "producer_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/producer"
  output_path = "${path.module}/.terraform/tmp/producer.zip"
}

# Consumer function archive
data "archive_file" "consumer_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/consumer"
  output_path = "${path.module}/.terraform/tmp/consumer.zip"
}

# Get Tasks function archive
data "archive_file" "get_tasks_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/get_tasks"
  output_path = "${path.module}/.terraform/tmp/get_tasks.zip"
}

# Reporter function archive
data "archive_file" "reporter_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/reporter"
  output_path = "${path.module}/.terraform/tmp/reporter.zip"
}

# -----------------------------------------------------------------------------
# Lambda Functions
# -----------------------------------------------------------------------------

# PRODUCER FUNCTION
# Receives task from API Gateway, stores in DynamoDB, sends to SQS
resource "aws_lambda_function" "producer" {
  function_name = local.lambda_functions.producer
  description   = "Creates tasks and sends them to SQS queue"
  
  # Deployment package
  filename         = data.archive_file.producer_zip.output_path
  source_code_hash = data.archive_file.producer_zip.output_base64sha256
  
  # Execution configuration
  handler     = "index.handler"
  runtime     = var.lambda_runtime
  memory_size = var.lambda_memory_size
  timeout     = var.lambda_timeout
  
  # IAM role
  role = aws_iam_role.lambda_role.arn
  
  # Environment variables passed to the function
  environment {
    variables = {
      SQS_QUEUE_URL     = aws_sqs_queue.task_queue.url
      DYNAMODB_TABLE    = aws_dynamodb_table.tasks.name
      SNS_TOPIC_ARN     = aws_sns_topic.notifications.arn
      ENVIRONMENT       = var.environment
    }
  }
  
  # Enable X-Ray tracing (optional, for debugging)
  tracing_config {
    mode = "PassThrough"
  }

  tags = {
    Name        = local.lambda_functions.producer
    Description = "Task producer function"
  }
}

# CONSUMER FUNCTION
# Triggered by SQS, processes tasks, updates DynamoDB
resource "aws_lambda_function" "consumer" {
  function_name = local.lambda_functions.consumer
  description   = "Processes tasks from SQS queue"
  
  filename         = data.archive_file.consumer_zip.output_path
  source_code_hash = data.archive_file.consumer_zip.output_base64sha256
  
  handler     = "index.handler"
  runtime     = var.lambda_runtime
  memory_size = var.lambda_memory_size
  timeout     = var.lambda_timeout
  
  role = aws_iam_role.lambda_role.arn
  
  environment {
    variables = {
      DYNAMODB_TABLE    = aws_dynamodb_table.tasks.name
      SNS_TOPIC_ARN     = aws_sns_topic.notifications.arn
      ENVIRONMENT       = var.environment
    }
  }

  tags = {
    Name        = local.lambda_functions.consumer
    Description = "Task consumer function"
  }
}

# GET TASKS FUNCTION
# Called by API Gateway to retrieve tasks from DynamoDB
resource "aws_lambda_function" "get_tasks" {
  function_name = local.lambda_functions.get_tasks
  description   = "Retrieves tasks from DynamoDB for dashboard"
  
  filename         = data.archive_file.get_tasks_zip.output_path
  source_code_hash = data.archive_file.get_tasks_zip.output_base64sha256
  
  handler     = "index.handler"
  runtime     = var.lambda_runtime
  memory_size = var.lambda_memory_size
  timeout     = var.lambda_timeout
  
  role = aws_iam_role.lambda_role.arn
  
  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.tasks.name
      ENVIRONMENT    = var.environment
    }
  }

  tags = {
    Name        = local.lambda_functions.get_tasks
    Description = "Task retrieval function"
  }
}

# REPORTER FUNCTION
# Triggered by EventBridge schedule to generate daily reports
resource "aws_lambda_function" "reporter" {
  function_name = local.lambda_functions.reporter
  description   = "Generates daily task statistics reports"
  
  filename         = data.archive_file.reporter_zip.output_path
  source_code_hash = data.archive_file.reporter_zip.output_base64sha256
  
  handler     = "index.handler"
  runtime     = var.lambda_runtime
  memory_size = var.lambda_memory_size
  timeout     = var.lambda_timeout
  
  role = aws_iam_role.lambda_role.arn
  
  environment {
    variables = {
      DYNAMODB_TABLE = aws_dynamodb_table.tasks.name
      SNS_TOPIC_ARN  = aws_sns_topic.notifications.arn
      ENVIRONMENT    = var.environment
    }
  }

  tags = {
    Name        = local.lambda_functions.reporter
    Description = "Daily report generator"
  }
}

# -----------------------------------------------------------------------------
# SQS Event Source Mapping
# -----------------------------------------------------------------------------
# IMPORTANT: This connects Lambda to SQS as an event source
# Lambda automatically polls SQS and invokes the function with messages

resource "aws_lambda_event_source_mapping" "sqs_trigger" {
  event_source_arn = aws_sqs_queue.task_queue.arn
  function_name    = aws_lambda_function.consumer.arn
  
  # Batch configuration
  batch_size                         = 10    # Process up to 10 messages at once
  maximum_batching_window_in_seconds = 5     # Wait up to 5 seconds to fill batch
  
  # Enable the trigger
  enabled = true

  # Scaling configuration for handling bursts
  scaling_config {
    maximum_concurrency = 5  # Maximum concurrent Lambda invocations
  }
}

# -----------------------------------------------------------------------------
# CloudWatch Log Groups
# -----------------------------------------------------------------------------
# Create log groups with retention policy (saves costs)

resource "aws_cloudwatch_log_group" "producer_logs" {
  name              = "/aws/lambda/${aws_lambda_function.producer.function_name}"
  retention_in_days = 7  # Keep logs for 7 days only (cost optimization)
}

resource "aws_cloudwatch_log_group" "consumer_logs" {
  name              = "/aws/lambda/${aws_lambda_function.consumer.function_name}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "get_tasks_logs" {
  name              = "/aws/lambda/${aws_lambda_function.get_tasks.function_name}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "reporter_logs" {
  name              = "/aws/lambda/${aws_lambda_function.reporter.function_name}"
  retention_in_days = 7
}
