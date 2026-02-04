# =============================================================================
# VARIABLES.TF - Input Variables
# =============================================================================
# Variables make your Terraform code reusable and configurable.
# 
# TERRAFORM CONCEPT: Variables
# - Variables are like function parameters - they let you customize behavior
# - You can set values via: command line, .tfvars files, or environment variables
# - Each variable can have: type, default value, description, and validation
# =============================================================================

# -----------------------------------------------------------------------------
# General Configuration
# -----------------------------------------------------------------------------

variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
  default     = "us-east-1"  # Best Free Tier coverage

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "AWS region must be in format: us-east-1, eu-west-1, etc."
  }
}

variable "project_name" {
  description = "Name of the project (used for naming resources)"
  type        = string
  default     = "task-queue"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

# -----------------------------------------------------------------------------
# SQS Configuration
# -----------------------------------------------------------------------------

variable "sqs_visibility_timeout" {
  description = "Time (in seconds) a message is hidden after being received"
  type        = number
  default     = 60  # Gives Lambda 60 seconds to process

  validation {
    condition     = var.sqs_visibility_timeout >= 0 && var.sqs_visibility_timeout <= 43200
    error_message = "Visibility timeout must be between 0 and 43200 seconds (12 hours)."
  }
}

variable "sqs_message_retention" {
  description = "Time (in seconds) messages are retained in queue"
  type        = number
  default     = 345600  # 4 days (within Free Tier best practice)
}

variable "sqs_max_receive_count" {
  description = "Number of times a message can be received before going to DLQ"
  type        = number
  default     = 3  # After 3 failed attempts, move to Dead Letter Queue
}

# -----------------------------------------------------------------------------
# DynamoDB Configuration
# -----------------------------------------------------------------------------

variable "dynamodb_billing_mode" {
  description = "DynamoDB billing mode: PROVISIONED (Free Tier) or PAY_PER_REQUEST"
  type        = string
  default     = "PROVISIONED"  # Required for Free Tier
}

variable "dynamodb_read_capacity" {
  description = "Read capacity units for DynamoDB (Free Tier: 25)"
  type        = number
  default     = 5  # Well within Free Tier limits
}

variable "dynamodb_write_capacity" {
  description = "Write capacity units for DynamoDB (Free Tier: 25)"
  type        = number
  default     = 5  # Well within Free Tier limits
}

# -----------------------------------------------------------------------------
# Lambda Configuration
# -----------------------------------------------------------------------------

variable "lambda_runtime" {
  description = "Lambda runtime environment"
  type        = string
  default     = "nodejs18.x"
}

variable "lambda_memory_size" {
  description = "Memory allocation for Lambda functions (MB)"
  type        = number
  default     = 128  # Minimum, keeps costs low
}

variable "lambda_timeout" {
  description = "Lambda function timeout in seconds"
  type        = number
  default     = 30
}

# -----------------------------------------------------------------------------
# EventBridge Configuration
# -----------------------------------------------------------------------------

variable "report_schedule" {
  description = "Cron expression for daily report (UTC time)"
  type        = string
  default     = "cron(0 8 * * ? *)"  # Every day at 8 AM UTC
}

# -----------------------------------------------------------------------------
# Notification Configuration
# -----------------------------------------------------------------------------

variable "notification_email" {
  description = "Email address for SNS notifications (optional)"
  type        = string
  default     = ""  # Leave empty to skip email subscription
}

# -----------------------------------------------------------------------------
# Local Variables (Computed Values)
# -----------------------------------------------------------------------------
# TERRAFORM CONCEPT: Locals
# - Locals are like constants that you compute once and reuse
# - They help reduce repetition and make code cleaner
# -----------------------------------------------------------------------------

locals {
  # Unique prefix for all resource names (avoids conflicts)
  resource_prefix = "${var.project_name}-${var.environment}"
  
  # Common tags (in addition to default_tags in provider)
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
  }
  
  # Lambda function names
  lambda_functions = {
    producer  = "${local.resource_prefix}-producer"
    consumer  = "${local.resource_prefix}-consumer"
    get_tasks = "${local.resource_prefix}-get-tasks"
    reporter  = "${local.resource_prefix}-reporter"
  }
}
