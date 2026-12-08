terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  # backend "s3" {
  # bucket = aws_s3_bucket.terraform_state.bucket
  # key    = "eks-petclinic/terraform.tfstate"
  # region = "us-east-1"
  # use_lockfile = true
  # }
  required_version = ">= 1.10.0"
}

provider "aws" {
  region = var.aws_region
}

# Fetch the current AWS Account ID to make the bucket name globally unique
data "aws_caller_identity" "current" {}

# 1. Create a S3 bucket to store the Terraform state file
resource "aws_s3_bucket" "terraform_state" {
  bucket = "tf-state-eks-petclinic-${data.aws_caller_identity.current.account_id}"
}

# 2. Enable Versioning

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# 3. Enable server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# 4. Block public access to the bucket
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}