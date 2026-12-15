provider "aws" {
  region = var.region

  # Every run assumes a role inside the target account. CI's OIDC identity is
  # only trusted by this one role, so a client-a-staging pipeline cannot reach
  # any other account even with a misconfigured workflow.
  assume_role {
    role_arn     = "arn:aws:iam::${var.account_id}:role/${var.deploy_role_name}"
    session_name = "terraform-${var.client_name}-${var.environment}"
  }

  # Hard stop if credentials resolve to the wrong account.
  allowed_account_ids = [var.account_id]

  # Applied to every taggable resource. Modules deliberately do NOT set these
  # keys in their own `tags` — duplicating a key between default_tags and a
  # resource's tags produces a perpetual diff in provider 4.x.
  default_tags {
    tags = {
      Client      = var.client_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "sammorgandk/unruffled-puffin"
      Stack       = "live/${var.client_name}/${var.environment}"
      DataClass   = "phi"
    }
  }
}
