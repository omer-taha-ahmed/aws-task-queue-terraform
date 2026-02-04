# 🚀 AWS Serverless Task Queue System with Terraform

A production-ready, event-driven task processing system built entirely with **AWS Free Tier** services and managed by **Terraform** Infrastructure as Code.

![AWS](https://img.shields.io/badge/AWS-Free%20Tier-orange?style=for-the-badge&logo=amazon-aws)
![Terraform](https://img.shields.io/badge/Terraform-IaC-purple?style=for-the-badge&logo=terraform)
![Status](https://img.shields.io/badge/Status-Production%20Ready-green?style=for-the-badge)

---

## 📋 Table of Contents

- [Project Overview](#-project-overview)
- [Architecture](#-architecture)
- [AWS Services Used](#-aws-services-used)
- [Prerequisites](#-prerequisites)
- [Installation Guide](#-installation-guide)
- [Deployment Guide](#-deployment-guide)
- [Testing the System](#-testing-the-system)
- [Monitoring & Alerts](#-monitoring--alerts)
- [Cleanup](#-cleanup)
- [Learning Objectives](#-learning-objectives)

---

## 🎯 Project Overview

### What We're Building

A **Serverless Task Queue & Processing System** - the same architecture pattern used by Netflix, Uber, and Amazon for handling millions of asynchronous operations.

### Key Features

| Feature | Description |
|---------|-------------|
| 📝 Task Creation | Submit tasks via REST API |
| ⚡ Async Processing | Tasks processed in background via SQS |
| 🔄 Auto Retry | Failed tasks automatically retry |
| 💀 Dead Letter Queue | Catches permanently failed tasks |
| 📊 Daily Reports | EventBridge schedules daily statistics |
| 🔔 Notifications | SNS alerts on completion/failure |
| 📈 Monitoring | CloudWatch alarms for queue depth |
| 🌐 Web Dashboard | Beautiful frontend to manage tasks |

### Business Use Case

```
Example: E-Commerce Order Processing

1. Customer places order → API receives request
2. Order queued in SQS → No server overload
3. Lambda processes order → Async, scalable
4. Status updated in DynamoDB → Real-time tracking
5. Customer notified via SNS → Email confirmation
6. Daily report generated → Business insights
```

---

## 🏗 Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    SERVERLESS TASK QUEUE SYSTEM                             │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│    ┌──────────┐     ┌─────────────┐     ┌─────────────┐     ┌──────────┐   │
│    │  Client  │────▶│ API Gateway │────▶│   Lambda    │────▶│   SQS    │   │
│    │  (Web)   │     │   (HTTP)    │     │ (Producer)  │     │ (Queue)  │   │
│    └──────────┘     └─────────────┘     └─────────────┘     └────┬─────┘   │
│                                                                   │         │
│                           ┌───────────────────────────────────────┘         │
│                           ▼                                                 │
│    ┌─────────────────────────────────────────────────────────────────────┐ │
│    │                      MESSAGE PROCESSING                              │ │
│    │                                                                      │ │
│    │  ┌─────────────┐     ┌─────────────┐     ┌─────────────────────┐   │ │
│    │  │   Lambda    │────▶│  DynamoDB   │────▶│        SNS          │   │ │
│    │  │ (Consumer)  │     │  (Storage)  │     │  (Notifications)    │   │ │
│    │  └──────┬──────┘     └─────────────┘     └─────────────────────┘   │ │
│    │         │                                                           │ │
│    │         ▼ (on failure after 3 retries)                              │ │
│    │  ┌─────────────┐                                                    │ │
│    │  │  SQS DLQ    │ ◀── Dead Letter Queue                              │ │
│    │  └─────────────┘                                                    │ │
│    └─────────────────────────────────────────────────────────────────────┘ │
│                                                                             │
│    ┌─────────────────────────────────────────────────────────────────────┐ │
│    │                    SCHEDULED OPERATIONS                              │ │
│    │                                                                      │ │
│    │  ┌─────────────┐     ┌─────────────┐     ┌─────────────────────┐   │ │
│    │  │ EventBridge │────▶│   Lambda    │────▶│        SNS          │   │ │
│    │  │  (Daily)    │     │ (Reporter)  │     │   (Daily Report)    │   │ │
│    │  └─────────────┘     └─────────────┘     └─────────────────────┘   │ │
│    └─────────────────────────────────────────────────────────────────────┘ │
│                                                                             │
│    ┌─────────────────────────────────────────────────────────────────────┐ │
│    │                         MONITORING                                   │ │
│    │                                                                      │ │
│    │  ┌─────────────┐     ┌─────────────┐     ┌─────────────────────┐   │ │
│    │  │ CloudWatch  │────▶│   Alarms    │────▶│        SNS          │   │ │
│    │  │  (Metrics)  │     │ (Threshold) │     │     (Alerts)        │   │ │
│    │  └─────────────┘     └─────────────┘     └─────────────────────┘   │ │
│    └─────────────────────────────────────────────────────────────────────┘ │
│                                                                             │
│    ┌────────────────────┐                                                  │
│    │   S3 (Frontend)    │ ◀── Static Website Hosting                       │
│    └────────────────────┘                                                  │
│                                                                             │
│    ╔════════════════════════════════════════════════════════════════════╗  │
│    ║          🔧 ALL INFRASTRUCTURE MANAGED BY TERRAFORM 🔧             ║  │
│    ╚════════════════════════════════════════════════════════════════════╝  │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 💰 AWS Services Used (All Free Tier!)

| Service | What It Does | Free Tier Limit |
|---------|--------------|-----------------|
| **Amazon SQS** | Message queue for decoupling | 1M requests/month |
| **Amazon EventBridge** | Event scheduling & routing | 14M events/month |
| **AWS Lambda** | Serverless compute | 1M requests, 400K GB-sec |
| **Amazon DynamoDB** | NoSQL database | 25 GB, 25 RCU/WCU |
| **Amazon SNS** | Notifications | 1M publishes, 1K emails |
| **Amazon API Gateway** | REST API | 1M calls/month (12 months) |
| **Amazon S3** | Static website hosting | 5 GB storage |
| **Amazon CloudWatch** | Monitoring & alarms | 10 alarms, 5 GB logs |

> ⚠️ **Cost Warning**: Stay within limits to avoid charges. Clean up resources when not using.

---

## 📚 Prerequisites

### Required Tools

1. **AWS Account** with Free Tier access
2. **AWS CLI** installed and configured
3. **Terraform** installed
4. **Git** for version control (optional)

### Verify AWS CLI
```bash
aws --version
aws sts get-caller-identity
```

---

## 💻 Installation Guide

### Step 1: Install Terraform on Windows

#### Option A: Using Chocolatey (Recommended)
```powershell
# Open PowerShell as Administrator
# Install Chocolatey if you don't have it:
Set-ExecutionPolicy Bypass -Scope Process -Force
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install Terraform
choco install terraform -y

# Verify installation
terraform --version
```

#### Option B: Manual Installation

1. **Download Terraform**
   - Go to: https://developer.hashicorp.com/terraform/downloads
   - Download the Windows AMD64 version (ZIP file)

2. **Extract the ZIP**
   - Extract `terraform.exe` to a folder, e.g., `C:\terraform`

3. **Add to PATH**
   - Open: **Settings** → **System** → **About** → **Advanced system settings**
   - Click: **Environment Variables**
   - Under **System variables**, find **Path** and click **Edit**
   - Click **New** and add: `C:\terraform`
   - Click **OK** on all windows

4. **Verify Installation**
   ```powershell
   # Open a NEW PowerShell window
   terraform --version
   ```

   Expected output:
   ```
   Terraform v1.x.x
   on windows_amd64
   ```

### Step 2: Verify AWS Credentials

```powershell
# Check if AWS CLI is configured
aws configure list

# Test your credentials
aws sts get-caller-identity
```

If not configured, run:
```powershell
aws configure
# Enter:
#   AWS Access Key ID: <your-key>
#   AWS Secret Access Key: <your-secret>
#   Default region: us-east-1
#   Output format: json
```

---

## 🚀 Deployment Guide

### Step 1: Navigate to Project Directory

```powershell
cd C:\Users\omar4\.gemini\antigravity\scratch\aws-task-queue-terraform
```

### Step 2: Initialize Terraform

```powershell
cd terraform

# Initialize Terraform (downloads providers)
terraform init
```

**What happens:**
- Downloads AWS provider plugin
- Downloads Archive provider plugin
- Creates `.terraform` directory
- Creates `.terraform.lock.hcl` lock file

Expected output:
```
Initializing the backend...
Initializing provider plugins...
- Finding hashicorp/aws versions matching "~> 5.0"...
- Installing hashicorp/aws v5.x.x...

Terraform has been successfully initialized!
```

### Step 3: Review the Plan

```powershell
# See what Terraform will create
terraform plan
```

**Review the output carefully!** It shows:
- Resources to be created (green `+`)
- Resources to be modified (yellow `~`)
- Resources to be destroyed (red `-`)

You should see approximately **30+ resources** to be created.

### Step 4: Apply the Configuration

```powershell
# Create all resources
terraform apply
```

1. Terraform shows the plan again
2. Type `yes` when prompted
3. Wait 2-5 minutes for all resources to be created

Expected output:
```
Apply complete! Resources: 30 added, 0 changed, 0 destroyed.

Outputs:

api_endpoint = "https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com"
website_url = "task-queue-dev-frontend-xxxxxxxx.s3-website-us-east-1.amazonaws.com"
s3_bucket_name = "task-queue-dev-frontend-xxxxxxxx"
...
```

### Step 5: Save the Outputs

```powershell
# Display all outputs
terraform output

# Save to a file for reference
terraform output > deployment-outputs.txt
```

### Step 6: Update Frontend with API Endpoint

1. **Get the API endpoint:**
   ```powershell
   terraform output api_endpoint
   ```

2. **Edit `frontend/app.js`:**
   - Open `C:\Users\omar4\.gemini\antigravity\scratch\aws-task-queue-terraform\frontend\app.js`
   - Find line: `const API_ENDPOINT = 'YOUR_API_ENDPOINT_HERE';`
   - Replace with your actual endpoint (without trailing slash)

   ```javascript
   const API_ENDPOINT = 'https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com';
   ```

### Step 7: Deploy Frontend to S3

```powershell
# Get bucket name
terraform output s3_bucket_name

# Upload frontend files
aws s3 sync ../frontend s3://YOUR_BUCKET_NAME_HERE

# Example:
aws s3 sync ../frontend s3://task-queue-dev-frontend-abc12345
```

### Step 8: Open Your Website

```powershell
# Get website URL
terraform output website_url
```

Open the URL in your browser! 🎉

---

## 🧪 Testing the System

### Test 1: Create a Task via Dashboard

1. Open the website URL in your browser
2. Fill in the form:
   - **Title**: "Test Task #1"
   - **Description**: "This is my first test task"
   - **Priority**: High
3. Click **Create Task**
4. Watch the task appear in the list

### Test 2: Create a Task via API (curl)

```powershell
# PowerShell
$API = "https://YOUR_API_ENDPOINT.execute-api.us-east-1.amazonaws.com"

Invoke-RestMethod -Uri "$API/tasks" -Method POST -ContentType "application/json" -Body '{"title":"API Test Task","description":"Created via API","priority":"urgent"}'
```

### Test 3: List All Tasks

```powershell
Invoke-RestMethod -Uri "$API/tasks" -Method GET
```

### Test 4: Check Task Processing

1. Create a task
2. Wait 10-30 seconds
3. Refresh the dashboard
4. Task status should change: `queued` → `processing` → `completed`

### Test 5: Check CloudWatch Logs

```powershell
# View producer logs
aws logs tail /aws/lambda/task-queue-dev-producer --follow

# View consumer logs
aws logs tail /aws/lambda/task-queue-dev-consumer --follow
```

### Test 6: Check SQS Queue

```powershell
# Get queue URL
terraform output sqs_queue_url

# Check messages in queue (should be 0 if processing works)
aws sqs get-queue-attributes --queue-url "YOUR_QUEUE_URL" --attribute-names ApproximateNumberOfMessages
```

---

## 📊 Monitoring & Alerts

### Subscribe to Notifications

```powershell
# Get SNS topic ARN
terraform output sns_topic_arn

# Subscribe your email
aws sns subscribe --topic-arn "YOUR_TOPIC_ARN" --protocol email --notification-endpoint your-email@example.com
```

**Important:** Check your email and click the confirmation link!

### CloudWatch Alarms

The following alarms are automatically created:

| Alarm | Trigger | Action |
|-------|---------|--------|
| Queue Depth High | >100 messages in queue | SNS notification |
| DLQ Has Messages | Any failed message in DLQ | SNS notification |
| Lambda Errors | >5 errors in 5 minutes | SNS notification |
| API Latency High | p95 latency >3 seconds | SNS notification |

### View Metrics in Console

1. Go to AWS Console → CloudWatch
2. Click **Metrics** → **All metrics**
3. Explore: SQS, Lambda, API Gateway

---

## 🧹 Cleanup

### Destroy All Resources

```powershell
cd terraform

# Empty S3 bucket first (required)
aws s3 rm s3://YOUR_BUCKET_NAME --recursive

# Destroy all infrastructure
terraform destroy
```

Type `yes` when prompted.

**This deletes:**
- All Lambda functions
- SQS queues
- DynamoDB table
- API Gateway
- S3 bucket
- SNS topic
- CloudWatch alarms
- IAM roles

> 💡 **This is the beauty of Terraform** - one command to clean up everything!

---

## 🎓 Learning Objectives

After completing this project, you understand:

### Message Queue Patterns
- ✅ Standard vs FIFO queues
- ✅ Visibility timeout
- ✅ Dead Letter Queues (DLQ)
- ✅ Message retention

### Event-Driven Architecture
- ✅ Async processing
- ✅ Service decoupling
- ✅ Event source mapping
- ✅ Partial batch failure handling

### Infrastructure as Code
- ✅ Terraform workflow (init, plan, apply, destroy)
- ✅ Providers and resources
- ✅ Variables and outputs
- ✅ State management

### Serverless Design
- ✅ Lambda triggers (API, SQS, EventBridge)
- ✅ IAM least-privilege policies
- ✅ Environment variables
- ✅ CloudWatch logging

### Scheduled Jobs
- ✅ EventBridge cron expressions
- ✅ Scheduled Lambda invocation
- ✅ Report generation

### Monitoring
- ✅ CloudWatch metrics
- ✅ CloudWatch alarms
- ✅ SNS notifications

---

## 📁 Project Structure

```
aws-task-queue-terraform/
├── terraform/                    # Infrastructure as Code
│   ├── providers.tf              # AWS provider configuration
│   ├── variables.tf              # Input variables
│   ├── outputs.tf                # Output values
│   ├── iam.tf                    # IAM roles and policies
│   ├── sqs.tf                    # SQS queues (main + DLQ)
│   ├── dynamodb.tf               # DynamoDB table
│   ├── sns.tf                    # SNS topic
│   ├── lambda.tf                 # Lambda functions
│   ├── api_gateway.tf            # HTTP API
│   ├── eventbridge.tf            # Scheduled events
│   ├── s3.tf                     # Static website
│   └── cloudwatch.tf             # Alarms
├── lambda/                       # Function code
│   ├── producer/index.js         # Creates tasks
│   ├── consumer/index.js         # Processes tasks
│   ├── get_tasks/index.js        # Retrieves tasks
│   └── reporter/index.js         # Daily reports
├── frontend/                     # Web dashboard
│   ├── index.html
│   ├── style.css
│   ├── app.js
│   └── error.html
└── README.md                     # This file
```

---

## 🔧 Terraform Commands Reference

| Command | Description |
|---------|-------------|
| `terraform init` | Initialize working directory |
| `terraform plan` | Preview changes |
| `terraform apply` | Apply changes |
| `terraform destroy` | Destroy all resources |
| `terraform output` | Show output values |
| `terraform validate` | Validate configuration |
| `terraform fmt` | Format code |
| `terraform state list` | List managed resources |

---

## 🤝 Contributing

This is a learning project. Feel free to:
- Add new features
- Improve the frontend
- Add more monitoring
- Create additional Lambda functions

---

## 📜 License

MIT License - Use this project to learn and build!

---

## 🙏 Acknowledgments

Built for mastering **AWS Solutions Architect** skills through hands-on practice.

**Remember:** The best way to learn cloud architecture is to BUILD things!

---

Made with ❤️ using AWS Free Tier + Terraform
