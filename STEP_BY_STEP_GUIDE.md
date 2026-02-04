# 📘 AWS Task Queue System - Complete Deployment Guide

> A beautiful step-by-step guide to deploy your first Terraform project

---

## 📋 Table of Contents

| Part | Title | Time |
|------|-------|------|
| 1 | [Install Terraform](#part-1-install-terraform) | 5 min |
| 2 | [Verify AWS Setup](#part-2-verify-aws-setup) | 2 min |
| 3 | [Deploy Infrastructure](#part-3-deploy-infrastructure) | 5 min |
| 4 | [Configure & Upload Frontend](#part-4-configure--upload-frontend) | 3 min |
| 5 | [Test Your System](#part-5-test-your-system) | 5 min |
| 6 | [Optional: Email Notifications](#part-6-optional-email-notifications) | 3 min |
| 7 | [Cleanup](#part-7-cleanup) | 2 min |

---

## Part 1: Install Terraform

### Step 1.1 — Open PowerShell as Administrator

| Action | Details |
|--------|---------|
| 1 | Click **Windows Start** button |
| 2 | Type `PowerShell` |
| 3 | Right-click on **Windows PowerShell** |
| 4 | Select **Run as administrator** |
| 5 | Click **Yes** when prompted |

---

### Step 1.2 — Install Chocolatey Package Manager

> [!NOTE]
> Chocolatey is a package manager for Windows (like apt for Linux). It makes installing tools easy.

**In PowerShell, paste this entire command and press Enter:**

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
```

| Expected Output | Meaning |
|-----------------|---------|
| `Chocolatey (choco.exe) is now ready` | ✅ Installation successful |

---

### Step 1.3 — Install Terraform

**In PowerShell, type:**

```powershell
choco install terraform -y
```

| Expected Output | Time |
|-----------------|------|
| `The install of terraform was successful` | ~1 minute |

---

### Step 1.4 — Verify Installation

> [!IMPORTANT]
> You must close PowerShell and open a **NEW** regular PowerShell window for this step.

| Action | Command |
|--------|---------|
| Open new PowerShell | Regular (not admin) |
| Check version | `terraform --version` |

| Expected Output |
|-----------------|
| `Terraform v1.7.x on windows_amd64` |

✅ **Terraform is ready!**

---

## Part 2: Verify AWS Setup

### Step 2.1 — Check AWS Credentials

| Action | Command | Expected Output |
|--------|---------|-----------------|
| Check AWS CLI | `aws --version` | `aws-cli/2.x.x ...` |
| Check credentials | `aws sts get-caller-identity` | Your Account ID and IAM user |

> [!TIP]
> If `aws sts get-caller-identity` shows an error, run `aws configure` and enter your AWS credentials.

✅ **AWS CLI is ready!**

---

## Part 3: Deploy Infrastructure

### Step 3.1 — Navigate to Project

| Action | Command |
|--------|---------|
| Go to project folder | `cd C:\Users\omar4\.gemini\antigravity\scratch\aws-task-queue-terraform\terraform` |

---

### Step 3.2 — Initialize Terraform

| Action | Command |
|--------|---------|
| Initialize | `terraform init` |

| What Happens |
|--------------|
| Downloads AWS provider plugins |
| Creates `.terraform` directory |
| Prepares Terraform for deployment |

| Expected Output |
|-----------------|
| `Terraform has been successfully initialized!` |

---

### Step 3.3 — Preview What Will Be Created

| Action | Command |
|--------|---------|
| Preview | `terraform plan` |

| What You'll See |
|-----------------|
| List of ~30 AWS resources to be created |
| SQS queues, Lambda functions, DynamoDB table, etc. |

---

### Step 3.4 — Deploy Everything

| Action | Command |
|--------|---------|
| Deploy | `terraform apply` |

| Prompt | Your Response |
|--------|---------------|
| `Do you want to perform these actions?` | Type `yes` and press Enter |

> [!NOTE]
> This takes **2-5 minutes**. You'll see resources being created one by one.

| Expected Output |
|-----------------|
| `Apply complete! Resources: 30 added, 0 changed, 0 destroyed.` |

---

### Step 3.5 — Save Your URLs

| Action | Command |
|--------|---------|
| Show all outputs | `terraform output` |

**Copy these 3 important values:**

| Output Name | What It Is | Example |
|-------------|------------|---------|
| `api_endpoint` | Your API URL | `https://abc123.execute-api.us-east-1.amazonaws.com` |
| `s3_bucket_name` | Your S3 bucket | `task-queue-dev-frontend-xyz789` |
| `website_url` | Your website | `task-queue-dev-frontend-xyz789.s3-website-us-east-1.amazonaws.com` |

> [!IMPORTANT]
> Write these down! You'll need them in the next steps.

✅ **Infrastructure deployed!**

---

## Part 4: Configure & Upload Frontend

### Step 4.1 — Update Frontend Configuration

| Action | Details |
|--------|---------|
| Open file | `C:\Users\omar4\.gemini\antigravity\scratch\aws-task-queue-terraform\frontend\app.js` |
| Find line | `const API_ENDPOINT = 'YOUR_API_ENDPOINT_HERE';` |
| Replace with | Your actual `api_endpoint` from Step 3.5 |

**Before:**
```javascript
const API_ENDPOINT = 'YOUR_API_ENDPOINT_HERE';
```

**After:**
```javascript
const API_ENDPOINT = 'https://abc123.execute-api.us-east-1.amazonaws.com';
```

> [!CAUTION]
> No trailing slash at the end of the URL!

| Action | Details |
|--------|---------|
| Save file | Press **Ctrl + S** |

---

### Step 4.2 — Upload Frontend to S3

| Action | Details |
|--------|---------|
| Go back to project root | `cd ..` |
| Upload files | `aws s3 sync frontend s3://YOUR_BUCKET_NAME` |

**Example:**
```powershell
aws s3 sync frontend s3://task-queue-dev-frontend-xyz789
```

| Expected Output |
|-----------------|
| `upload: frontend\app.js ...` |
| `upload: frontend\index.html ...` |
| `upload: frontend\style.css ...` |

✅ **Frontend uploaded!**

---

### Step 4.3 — Open Your Website

| Action | Details |
|--------|---------|
| Open browser | Chrome, Firefox, or Edge |
| Go to | Your `website_url` from Step 3.5 |

**Example URL:**
```
http://task-queue-dev-frontend-xyz789.s3-website-us-east-1.amazonaws.com
```

| What You Should See |
|--------------------|
| 🎨 Beautiful dark-themed dashboard |
| 📊 Stats cards (Total, Queued, Processing, Completed) |
| 📝 Create Task form |
| 📋 Task list |

✅ **Your website is live!**

---

## Part 5: Test Your System

### Test 1 — Create a Task

| Step | Action |
|------|--------|
| 1 | Fill **Task Title**: `My First Task` |
| 2 | Fill **Description**: `Testing the system` |
| 3 | Select **Priority**: High |
| 4 | Click **Create Task** |

| Expected Result |
|-----------------|
| ✅ Success message appears |
| ✅ Task shows in list with status `queued` |

---

### Test 2 — Watch Task Processing

| Step | Action |
|------|--------|
| 1 | Wait 10-30 seconds |
| 2 | Click **Refresh** button |

| Expected Result |
|-----------------|
| Task status changes: `queued` → `processing` → `completed` |

---

### Test 3 — Check Task Stats

| What to Check | Where |
|---------------|-------|
| Total tasks count | Stats card at top |
| Completed count | Should increase |
| Processing time | Shown on completed tasks |

✅ **System working perfectly!**

---

## Part 6: Optional — Email Notifications

### Step 6.1 — Get SNS Topic ARN

| Action | Command |
|--------|---------|
| In terraform folder | `terraform output sns_topic_arn` |

---

### Step 6.2 — Subscribe Your Email

```powershell
aws sns subscribe --topic-arn "YOUR_TOPIC_ARN" --protocol email --notification-endpoint "your-email@example.com"
```

---

### Step 6.3 — Confirm Subscription

| Step | Action |
|------|--------|
| 1 | Check your email inbox |
| 2 | Open email from "AWS Notifications" |
| 3 | Click **Confirm subscription** link |

✅ **Now you'll receive email notifications!**

---

## Part 7: Cleanup

> [!WARNING]
> Only do this when you're completely done with the project. This deletes everything!

### Step 7.1 — Empty S3 Bucket

```powershell
aws s3 rm s3://YOUR_BUCKET_NAME --recursive
```

---

### Step 7.2 — Destroy All Infrastructure

| Action | Command |
|--------|---------|
| Navigate to terraform folder | `cd terraform` |
| Destroy | `terraform destroy` |
| Confirm | Type `yes` and press Enter |

| What Gets Deleted |
|-------------------|
| All Lambda functions |
| SQS queues |
| DynamoDB table |
| API Gateway |
| S3 bucket |
| SNS topic |
| CloudWatch alarms |
| IAM roles |

✅ **Everything cleaned up!**

---

## 🎯 Quick Reference

| Task | Command |
|------|---------|
| Initialize Terraform | `terraform init` |
| Preview changes | `terraform plan` |
| Deploy | `terraform apply` |
| Show URLs | `terraform output` |
| Upload frontend | `aws s3 sync frontend s3://BUCKET` |
| Destroy everything | `terraform destroy` |

---

## 🆘 Common Issues

| Problem | Solution |
|---------|----------|
| `terraform: command not found` | Close and reopen PowerShell |
| `No valid credential sources` | Run `aws configure` |
| Website shows 403 | Wait 2 minutes, refresh |
| Tasks stuck in queued | Wait 30 seconds, refresh |

---

## 🎉 Congratulations!

You have successfully:

| ✅ Skill | What You Learned |
|---------|------------------|
| Terraform | Infrastructure as Code deployment |
| SQS | Message queue patterns |
| EventBridge | Scheduled cloud jobs |
| Lambda | Serverless computing |
| DynamoDB | NoSQL database |
| S3 | Static website hosting |

**You're on your way to becoming a Senior Cloud Solutions Architect!**
