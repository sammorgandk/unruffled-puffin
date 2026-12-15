provider "aws" {
  region = var.region

  assume_role {
    role_arn     = "arn:aws:iam::${var.account_id}:role/${var.deploy_role_name}"
    session_name = "terraform-${var.client_name}-${var.environment}"
  }

  allowed_account_ids = [var.account_id]

  default_tags {
    tags = {
      Client      = var.client_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "sammorgandk/unruffled-puffin"
      Stack       = "live/${var.client_name}/${var.environment}"
      DataClass   = "internal"
    }
  }
}
