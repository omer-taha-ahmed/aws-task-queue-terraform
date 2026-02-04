# =============================================================================
# DYNAMODB.TF - NoSQL Database Configuration
# =============================================================================
# DynamoDB is AWS's fully managed NoSQL database.
#
# KEY CONCEPTS:
# 1. Table: The container for your data (like a SQL table)
# 2. Partition Key: Primary key for distributing data
# 3. Sort Key: Optional secondary key for organizing data within partition
# 4. GSI (Global Secondary Index): Query data by different attributes
# 5. TTL (Time to Live): Automatically delete old records
#
# CAPACITY MODES:
# - PROVISIONED: You specify read/write capacity (Free Tier eligible)
# - PAY_PER_REQUEST: Pay per operation (more expensive, auto-scales)
#
# FREE TIER: 25 GB storage, 25 read/write capacity units
# =============================================================================

# -----------------------------------------------------------------------------
# Tasks Table
# -----------------------------------------------------------------------------
# Stores all task information

resource "aws_dynamodb_table" "tasks" {
  name         = "${local.resource_prefix}-tasks"
  billing_mode = var.dynamodb_billing_mode

  # Capacity settings (only for PROVISIONED mode)
  read_capacity  = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_read_capacity : null
  write_capacity = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_write_capacity : null

  # Primary Key: taskId (unique identifier for each task)
  hash_key = "taskId"

  # Define the primary key attribute
  attribute {
    name = "taskId"
    type = "S"  # S = String, N = Number, B = Binary
  }

  # Define attribute for GSI (status queries)
  attribute {
    name = "status"
    type = "S"
  }

  # Define attribute for GSI (date queries)
  attribute {
    name = "createdDate"
    type = "S"
  }

  # -----------------------------------------------------------------------------
  # Global Secondary Index: Query by Status
  # -----------------------------------------------------------------------------
  # Allows efficient queries like: "Get all tasks with status = 'pending'"
  
  global_secondary_index {
    name            = "StatusIndex"
    hash_key        = "status"
    range_key       = "createdDate"
    projection_type = "ALL"  # Include all attributes in the index

    # Capacity for the index (Free Tier considerations)
    read_capacity  = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_read_capacity : null
    write_capacity = var.dynamodb_billing_mode == "PROVISIONED" ? var.dynamodb_write_capacity : null
  }

  # -----------------------------------------------------------------------------
  # Time to Live (TTL)
  # -----------------------------------------------------------------------------
  # Automatically delete tasks older than X days
  # The 'expiresAt' attribute must contain Unix timestamp
  
  ttl {
    enabled        = true
    attribute_name = "expiresAt"
  }

  # -----------------------------------------------------------------------------
  # Point-in-Time Recovery (PITR)
  # -----------------------------------------------------------------------------
  # Enables continuous backups - can restore to any point in last 35 days
  # Note: Not in Free Tier, but good practice for production
  
  point_in_time_recovery {
    enabled = false  # Disabled to stay in Free Tier
  }

  # -----------------------------------------------------------------------------
  # Encryption
  # -----------------------------------------------------------------------------
  # Data is encrypted at rest using AWS managed key (free)
  
  server_side_encryption {
    enabled = true
  }

  tags = {
    Name        = "${local.resource_prefix}-tasks"
    Description = "Task storage for the queue processing system"
  }
}
