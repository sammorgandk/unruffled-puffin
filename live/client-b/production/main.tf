# client-b / production
#
# Module sources are pinned to release tags of the form module-<name>/vX.Y.Z.
# Upgrading this environment to a newer module is a one-line change to `ref`
# reviewed in its own PR. Nothing in live/ may reference a branch or a
# relative path into modules/ — CI rejects it (.github/workflows/policy.yml).
#
# <ORG> placeholder: replace example-org with the real GitHub organisation.

locals {
  name = "${var.client_name}-${var.environment}" # client-a-staging — matches legacy resource names
}

# ---------------------------------------------------------------------------
# Encryption — one CMK for all data at rest in this client/environment.
#
# module.kms and module.eks reference each other at module level (the key
# policy names the EKS cluster and node roles; EKS resources use the key).
# Terraform's graph is per-resource and these two roles depend on nothing, so
# no resource cycle exists. The EBS CSI role is the exception: it depends on
# the cluster, so module-eks attaches a KMS grant for it instead (v1.0.1).
# ---------------------------------------------------------------------------

module "kms" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/kms?ref=module-kms/v1.0.0"

  client_name         = var.client_name
  environment         = var.environment
  region              = var.region
  key_admin_role_arns = var.key_admin_role_arns
  key_user_role_arns = [
    module.eks.cluster_role_arn,
    module.eks.node_role_arn,
  ]
}

# ---------------------------------------------------------------------------
# Network — client-b has opted in to module-vpc v1.1.0 (flow logs).
# ---------------------------------------------------------------------------

module "vpc" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/vpc?ref=module-vpc/v1.1.0"

  name                 = local.name
  cidr_block           = var.vpc_cidr
  azs                  = var.azs
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  cluster_name         = local.name

  # v1.1.0 input. Absent from v1.0.0, so client-a cannot set it and does not need to.
  enable_flow_logs      = true
  flow_logs_kms_key_arn = module.kms.key_arn
}

# ---------------------------------------------------------------------------
# Compute
# ---------------------------------------------------------------------------

module "eks" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/eks?ref=module-eks/v1.0.1"

  name            = local.name
  cluster_version = var.eks_version
  subnet_ids      = module.vpc.private_subnet_ids
  kms_key_arn     = module.kms.key_arn

  node_instance_types = var.eks_node_instance_types
  node_min_size       = var.eks_node_min_size
  node_max_size       = var.eks_node_max_size
  node_desired_size   = var.eks_node_desired_size

  endpoint_public_access       = var.eks_endpoint_public_access
  endpoint_public_access_cidrs = var.eks_endpoint_public_access_cidrs
}

# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

module "rds" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/rds?ref=module-rds/v1.1.0"

  identifier     = "${local.name}-postgres" # legacy identifier; changing it replaces the instance
  engine_version = var.rds_engine_version
  instance_class = var.rds_instance_class

  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_max_allocated_storage
  multi_az              = var.rds_multi_az

  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.private_subnet_ids
  allowed_security_group_ids = [module.eks.cluster_security_group_id]

  kms_key_arn             = module.kms.key_arn
  backup_retention_period = var.rds_backup_retention_period
  deletion_protection     = var.rds_deletion_protection
}
