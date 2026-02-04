# =============================================================================
# OUTPUTS.TF - Output Values
# =============================================================================
# Outputs display important values after Terraform applies changes.
#
# TERRAFORM CONCEPT: Outputs
# - Display values after terraform apply
# - Can be queried with: terraform output <name>
# - Can be used by other Terraform modules
# - Useful for automation scripts
#
# These outputs will be displayed when you run:
# terraform output
# =============================================================================

# -----------------------------------------------------------------------------
# API Gateway Outputs
# -----------------------------------------------------------------------------

output "api_endpoint" {
  description = "API Gateway endpoint URL (use this in your frontend)"
  value       = aws_apigatewayv2_stage.default.invoke_url
}

output "api_id" {
  description = "API Gateway ID"
  value       = aws_apigatewayv2_api.main.id
}

# -----------------------------------------------------------------------------
# S3 Website Outputs
# -----------------------------------------------------------------------------

output "website_url" {
  description = "S3 static website URL (open this in your browser)"
  value       = aws_s3_bucket_website_configuration.frontend.website_endpoint
}

output "s3_bucket_name" {
  description = "S3 bucket name (for uploading frontend files)"
  value       = aws_s3_bucket.frontend.id
}

# -----------------------------------------------------------------------------
# SQS Outputs
# -----------------------------------------------------------------------------

output "sqs_queue_url" {
  description = "SQS Queue URL"
  value       = aws_sqs_queue.task_queue.url
}

output "sqs_dlq_url" {
  description = "Dead Letter Queue URL"
  value       = aws_sqs_queue.dlq.url
}

# -----------------------------------------------------------------------------
# DynamoDB Outputs
# -----------------------------------------------------------------------------

output "dynamodb_table_name" {
  description = "DynamoDB table name"
  value       = aws_dynamodb_table.tasks.name
}

# -----------------------------------------------------------------------------
# Lambda Outputs
# -----------------------------------------------------------------------------

output "lambda_producer_name" {
  description = "Producer Lambda function name"
  value       = aws_lambda_function.producer.function_name
}

output "lambda_consumer_name" {
  description = "Consumer Lambda function name"
  value       = aws_lambda_function.consumer.function_name
}

# -----------------------------------------------------------------------------
# SNS Outputs
# -----------------------------------------------------------------------------

output "sns_topic_arn" {
  description = "SNS Topic ARN for notifications"
  value       = aws_sns_topic.notifications.arn
}

# -----------------------------------------------------------------------------
# Helpful Commands Output
# -----------------------------------------------------------------------------

output "next_steps" {
  description = "What to do next after terraform apply"
  value       = <<-EOT
    
    ============================================
    🎉 DEPLOYMENT SUCCESSFUL!
    ============================================
    
    Next steps:
    
    1. Upload frontend files to S3:
       aws s3 sync ../frontend s3://${aws_s3_bucket.frontend.id}
    
    2. Update frontend with API endpoint:
       Edit frontend/app.js and set:
       const API_ENDPOINT = '${aws_apigatewayv2_stage.default.invoke_url}'
    
    3. Open the website:
       ${aws_s3_bucket_website_configuration.frontend.website_endpoint}
    
    4. (Optional) Subscribe email to notifications:
       aws sns subscribe --topic-arn ${aws_sns_topic.notifications.arn} --protocol email --notification-endpoint YOUR_EMAIL
    
    ============================================
  EOT
}
