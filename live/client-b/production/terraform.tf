terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  # One state per client per environment, in that environment's own account.
  # Backend blocks cannot reference variables, so these are literal.
  #
  # DynamoDB locking rather than `use_lockfile`: the legacy setup.tf used
  # use_lockfile, which only exists in Terraform >= 1.10 and fails on the
  # >= 1.3 floor this repo declares.
  backend "s3" {
    bucket         = "client-b-production-tfstate-444444444444"
    key            = "platform/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "client-b-production-tfstate-lock"
    encrypt        = true
    role_arn       = "arn:aws:iam::444444444444:role/terraform-state"
  }
}
