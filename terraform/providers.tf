# =============================================================================
# PROVIDERS.TF - AWS Provider Configuration
# =============================================================================
# This file tells Terraform which cloud provider to use and how to connect to it.
# 
# TERRAFORM CONCEPT: Providers
# - Providers are plugins that Terraform uses to interact with cloud APIs
# - Each provider has its own set of resources it can manage
# - The AWS provider requires credentials (uses AWS CLI credentials by default)
# =============================================================================

# Terraform configuration block
# This specifies the version requirements for Terraform and providers
terraform {
  # Minimum Terraform version required
  required_version = ">= 1.0.0"

  # Provider version constraints
  required_providers {
    aws = {
      source  = "hashicorp/aws"  # Official AWS provider from HashiCorp
      version = "~> 5.0"          # Use version 5.x (latest stable)
    }
    
    # Archive provider - used to zip Lambda function code
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"
    }
    
    # Random provider - used to generate unique names
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

# =============================================================================
# AWS Provider Configuration
# =============================================================================
# IMPORTANT: Terraform will use your AWS CLI credentials automatically.
# Make sure you've run: aws configure
# =============================================================================

provider "aws" {
  region = var.aws_region  # Uses variable from variables.tf
  
  # NOTE: Default tags removed due to AWS provider bug with tags_all
  # Tags are applied directly to each resource instead
}

# Archive provider (no configuration needed)
provider "archive" {}

# Random provider (no configuration needed)
provider "random" {}
