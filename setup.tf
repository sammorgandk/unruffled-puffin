terraform {
  required_version = ">= 1.3.0"

  backend "s3" {
    bucket       = "my-terraform-state-bucket"
    key          = "terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
    }
  }
}

# ---- Client A ----

module "client-a-staging" {
  source = "./client-a/staging"

  account_id   = var.account_id
  region       = var.region
  client_name  = "client-a"
  environment  = "staging"
}

module "client-a-production" {
  source = "./client-a/production"

  account_id   = var.account_id
  region       = var.region
  client_name  = "client-a"
  environment  = "production"
}

# ---- Client B ----

module "client-b-staging" {
  source = "./client-b/staging"

  account_id   = var.account_id
  region       = var.region
  client_name  = "client-b"
  environment  = "staging"
}

module "client-b-production" {
  source = "./client-b/production"

  account_id   = var.account_id
  region       = var.region
  client_name  = "client-b"
  environment  = "production"
}
