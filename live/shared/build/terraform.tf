terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
    }
  }

  backend "s3" {
    bucket         = "shared-build-tfstate-555555555555"
    key            = "platform/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "shared-build-tfstate-lock"
    encrypt        = true
    role_arn       = "arn:aws:iam::555555555555:role/terraform-state"
  }
}
