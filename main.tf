terraform {
  required_version = ">= 1.3.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
provider "aws" {
  region = "eu-west-2"
}

# Deliberately misconfigured: an E2E fixture for ArkWarden. Do not apply.

resource "aws_s3_bucket" "logs" {
  bucket = "arkwarden-e2e-fixture-logs"
}

resource "aws_kms_key" "logs" {
  description         = "CMK for S3 log bucket encryption"
  enable_key_rotation = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.logs.arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "logs" {
  bucket                  = aws_s3_bucket.logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_security_group" "web" {
  name        = "e2e-web"
  description = "e2e fixture"

  ingress {
    description = "ssh from an approved network"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.allowed_egress_cidr]
  }
}

resource "aws_db_instance" "app" {
  identifier          = "e2e-app"
  engine              = "postgres"
  instance_class      = "db.t3.micro"
  allocated_storage   = 20
  username            = "app"
  password            = var.db_password
  storage_encrypted   = true
  publicly_accessible = false
  skip_final_snapshot = true
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "allowed_ssh_cidr" {
  type        = string
  description = "CIDR block permitted to reach SSH on the web security group"
}

variable "allowed_egress_cidr" {
  type        = string
  description = "CIDR block permitted for outbound traffic from the web security group"
}
