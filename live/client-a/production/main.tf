# client-a / production
#
# Module sources are pinned to release tags of the form module-<name>/vX.Y.Z.
# Upgrading this environment to a newer module is a one-line change to `ref`
# reviewed in its own PR. Nothing in live/ may reference a branch or a
# relative path into modules/ — CI rejects it (.github/workflows/policy.yml).
#
# <ORG> placeholder: replace example-org with the real GitHub organisation.

locals {
  # Legacy naming. The flat layout named this environment "ClientA-Prod" with
  # mixed case. EKS cluster name, IAM role names and the node group name are
  # all ForceNew, so they are preserved verbatim; tags are normalised via
  # default_tags instead. Renaming is a separate, scheduled migration.
  name = "ClientA-Prod"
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
# Network — client-a is pinned to module-vpc v1.0.0.
# This environment already used modules/vpc by relative path, so resource
# addresses under module.vpc are unchanged and need no `moved` blocks.
# ---------------------------------------------------------------------------

module "vpc" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/vpc?ref=module-vpc/v1.0.0"

  name                 = local.name
  cidr_block           = var.vpc_cidr
  azs                  = var.azs
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  cluster_name         = local.name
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

  # Legacy IAM names (ForceNew on the cluster if changed).
  cluster_role_name = "ClientA-Prod-EKS-ClusterRole"
  node_role_name    = "ClientA-Prod-EKS-NodeRole"
  node_group_name   = "ClientA-Prod-Nodes"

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

  # Legacy identifier. Subnet group and SG names derive from it and also match
  # the legacy names (client-a-prod-db-subnet-group, client-a-prod-rds-sg).
  identifier     = "client-a-prod-postgres"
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
