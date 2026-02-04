# =============================================================================
# API_GATEWAY.TF - HTTP API Configuration
# =============================================================================
# API Gateway provides a front door for your Lambda functions.
#
# API TYPES:
# 1. REST API: Full-featured, more control, higher cost
# 2. HTTP API: Simpler, faster, cheaper, 70% less cost! (We use this)
# 3. WebSocket API: Real-time, two-way communication
#
# KEY CONCEPTS:
# 1. Routes: URL paths that map to integrations
# 2. Integrations: Connect routes to backends (Lambda, HTTP)
# 3. Stages: Deployment environments (dev, staging, prod)
# 4. CORS: Cross-Origin Resource Sharing for web apps
#
# FREE TIER: 1 million API calls/month (first 12 months)
# =============================================================================

# -----------------------------------------------------------------------------
# HTTP API
# -----------------------------------------------------------------------------
# Using HTTP API (v2) because it's cheaper and simpler

resource "aws_apigatewayv2_api" "main" {
  name          = "${local.resource_prefix}-api"
  description   = "Task Queue API"
  protocol_type = "HTTP"

  # CORS Configuration
  # Allows our frontend (hosted on S3) to call this API
  cors_configuration {
    allow_origins     = ["*"]  # In production, specify your domain
    allow_methods     = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_headers     = ["Content-Type", "Authorization", "X-Amz-Date", "X-Api-Key"]
    expose_headers    = ["Content-Type"]
    max_age           = 86400  # Cache preflight for 24 hours
    allow_credentials = false
  }

  tags = {
    Name        = "${local.resource_prefix}-api"
    Description = "Task Queue HTTP API"
  }
}

# -----------------------------------------------------------------------------
# Lambda Integrations
# -----------------------------------------------------------------------------
# Connect API routes to Lambda functions

# Producer integration (POST /tasks)
resource "aws_apigatewayv2_integration" "producer" {
  api_id           = aws_apigatewayv2_api.main.id
  integration_type = "AWS_PROXY"  # Lambda proxy integration

  integration_uri        = aws_lambda_function.producer.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"  # Use the new payload format
}

# Get Tasks integration (GET /tasks)
resource "aws_apigatewayv2_integration" "get_tasks" {
  api_id           = aws_apigatewayv2_api.main.id
  integration_type = "AWS_PROXY"

  integration_uri        = aws_lambda_function.get_tasks.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
}

# -----------------------------------------------------------------------------
# Routes
# -----------------------------------------------------------------------------
# Define URL paths and methods

# POST /tasks - Create a new task
resource "aws_apigatewayv2_route" "create_task" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "POST /tasks"
  target    = "integrations/${aws_apigatewayv2_integration.producer.id}"
}

# GET /tasks - List all tasks
resource "aws_apigatewayv2_route" "list_tasks" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "GET /tasks"
  target    = "integrations/${aws_apigatewayv2_integration.get_tasks.id}"
}

# GET /tasks/{taskId} - Get a specific task
resource "aws_apigatewayv2_route" "get_task" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "GET /tasks/{taskId}"
  target    = "integrations/${aws_apigatewayv2_integration.get_tasks.id}"
}

# -----------------------------------------------------------------------------
# Stage (Deployment)
# -----------------------------------------------------------------------------
# A stage is a "snapshot" of the API configuration

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.main.id
  name        = "$default"  # Default stage (no stage prefix in URL)
  auto_deploy = true        # Automatically deploy changes

  # Access logging
  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_logs.arn
    format = jsonencode({
      requestId         = "$context.requestId"
      ip                = "$context.identity.sourceIp"
      requestTime       = "$context.requestTime"
      httpMethod        = "$context.httpMethod"
      routeKey          = "$context.routeKey"
      status            = "$context.status"
      responseLength    = "$context.responseLength"
      integrationError  = "$context.integrationErrorMessage"
    })
  }

  # Throttling (protect against abuse)
  default_route_settings {
    throttling_burst_limit = 100
    throttling_rate_limit  = 50
  }

  tags = {
    Name = "${local.resource_prefix}-api-stage"
  }
}

# CloudWatch log group for API Gateway
resource "aws_cloudwatch_log_group" "api_logs" {
  name              = "/aws/apigateway/${local.resource_prefix}-api"
  retention_in_days = 7
}
