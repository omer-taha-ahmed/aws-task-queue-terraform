# =============================================================================
# S3.TF - Static Website Hosting
# =============================================================================
# S3 can host static websites (HTML, CSS, JS) without a web server.
#
# KEY CONCEPTS:
# 1. Bucket: Container for objects (files)
# 2. Objects: The files stored in the bucket
# 3. Static Website Hosting: Serve files as a website
# 4. Bucket Policy: Who can access the bucket
#
# SECURITY NOTE:
# For production, use CloudFront in front of S3 for HTTPS and caching.
# We skip CloudFront here to keep it simple and within Free Tier.
#
# FREE TIER: 5 GB storage, 20,000 GET, 2,000 PUT requests
# =============================================================================

# Generate unique bucket name suffix
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# -----------------------------------------------------------------------------
# S3 Bucket for Frontend
# -----------------------------------------------------------------------------

resource "aws_s3_bucket" "frontend" {
  bucket = "${local.resource_prefix}-frontend-${random_id.bucket_suffix.hex}"

  # Force destroy allows Terraform to delete bucket even with objects
  # CAUTION: This deletes all files when you run terraform destroy!
  force_destroy = true

  tags = {
    Name        = "${local.resource_prefix}-frontend"
    Description = "Static website hosting for task queue dashboard"
  }
}

# -----------------------------------------------------------------------------
# Bucket Public Access Block
# -----------------------------------------------------------------------------
# By default, S3 blocks all public access. We need to allow it for website.

resource "aws_s3_bucket_public_access_block" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  # Allow public access for website hosting
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# -----------------------------------------------------------------------------
# Static Website Configuration
# -----------------------------------------------------------------------------

resource "aws_s3_bucket_website_configuration" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  # Index document (homepage)
  index_document {
    suffix = "index.html"
  }

  # Error document (404 page)
  error_document {
    key = "error.html"
  }
}

# -----------------------------------------------------------------------------
# Bucket Policy - Allow Public Read
# -----------------------------------------------------------------------------

resource "aws_s3_bucket_policy" "frontend_policy" {
  bucket = aws_s3_bucket.frontend.id

  # Depends on public access block being configured first
  depends_on = [aws_s3_bucket_public_access_block.frontend]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.frontend.arn}/*"
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# CORS Configuration
# -----------------------------------------------------------------------------
# Allow the website to make API calls

resource "aws_s3_bucket_cors_configuration" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["*"]
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}
