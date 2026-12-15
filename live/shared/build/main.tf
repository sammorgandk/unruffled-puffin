# shared / build — the account that owns container images.
#
# Two repositories per application:
#   api      long-term; only images built from `main` or a release tag
#   api-dev  PR builds; 14-day expiry so the long-term repo stays clean
#
# Client clusters pull cross-account via the repository policy; CI pushes via
# the gha-ecr-push-api role (docs/oidc-trust-policies.md).

locals {
  name = "${var.client_name}-${var.environment}" # shared-build
}

module "kms" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/kms?ref=module-kms/v1.0.0"

  client_name         = var.client_name
  environment         = var.environment
  region              = var.region
  key_admin_role_arns = var.key_admin_role_arns

  # ECR decrypts layers on behalf of pullers via the service, so only ECR
  # itself needs the key; no role list required here.
  via_services = ["ecr"]
}

module "ecr_api" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/ecr?ref=module-ecr/v1.0.0"

  name                = "api"
  kms_key_arn         = module.kms.key_arn
  pull_principal_arns = var.pull_principal_arns
  # Long-term: never expire tagged images; untagged manifests go after 7 days.
}

module "ecr_api_dev" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/ecr?ref=module-ecr/v1.0.0"

  name                 = "api-dev"
  kms_key_arn          = module.kms.key_arn
  pull_principal_arns  = [] # dev images are never deployed to a client cluster
  untagged_expiry_days = 1
  pr_image_keep_count  = var.dev_pr_image_keep_count
  tagged_expiry_days   = var.dev_tagged_expiry_days
}
