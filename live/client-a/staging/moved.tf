# State migration: legacy flat layout -> module layout.
#
# Context: the legacy root (setup.tf) held all four environments in ONE state
# file, each wrapped in a module call named module.client-a-staging etc.
# MIGRATION.md step 2 splits that file so this root's state contains only
# module.client-a-staging.*. The blocks below then re-address every resource
# into its new module home. `moved` blocks are declarative, reviewed in this
# PR, idempotent, and can be deleted once every state has been migrated.
#
# `from` addresses are derived from client-a/staging/main.tf at git tag
# `baseline` (commit e93f369). They were not checked against a real state
# file — verify with `terraform state list` before applying.
#
# Deliberately NOT moved here:
#   module.client-a-staging.aws_db_instance.main
# Enabling storage_encrypted on an existing instance is ForceNew. Moving it
# would make `apply` destroy the production database and create an empty
# encrypted one. The instance is migrated via encrypted snapshot restore and
# `terraform import` instead — see MIGRATION.md step 4.

# ---- VPC -------------------------------------------------------------------

moved {
  from = module.client-a-staging.aws_vpc.main
  to   = module.vpc.aws_vpc.this
}

moved {
  from = module.client-a-staging.aws_subnet.public_1
  to   = module.vpc.aws_subnet.public[0]
}

moved {
  from = module.client-a-staging.aws_subnet.public_2
  to   = module.vpc.aws_subnet.public[1]
}

moved {
  from = module.client-a-staging.aws_subnet.private_1
  to   = module.vpc.aws_subnet.private[0]
}

moved {
  from = module.client-a-staging.aws_subnet.private_2
  to   = module.vpc.aws_subnet.private[1]
}

moved {
  from = module.client-a-staging.aws_internet_gateway.main
  to   = module.vpc.aws_internet_gateway.this
}

moved {
  from = module.client-a-staging.aws_eip.nat
  to   = module.vpc.aws_eip.nat
}

moved {
  from = module.client-a-staging.aws_nat_gateway.main
  to   = module.vpc.aws_nat_gateway.this
}

moved {
  from = module.client-a-staging.aws_route_table.public
  to   = module.vpc.aws_route_table.public
}

moved {
  from = module.client-a-staging.aws_route_table.private
  to   = module.vpc.aws_route_table.private
}

moved {
  from = module.client-a-staging.aws_route_table_association.public_1
  to   = module.vpc.aws_route_table_association.public[0]
}

moved {
  from = module.client-a-staging.aws_route_table_association.public_2
  to   = module.vpc.aws_route_table_association.public[1]
}

moved {
  from = module.client-a-staging.aws_route_table_association.private_1
  to   = module.vpc.aws_route_table_association.private[0]
}

moved {
  from = module.client-a-staging.aws_route_table_association.private_2
  to   = module.vpc.aws_route_table_association.private[1]
}

# ---- EKS -------------------------------------------------------------------

moved {
  from = module.client-a-staging.aws_iam_role.eks_cluster
  to   = module.eks.aws_iam_role.cluster
}

moved {
  from = module.client-a-staging.aws_iam_role_policy_attachment.eks_cluster_policy
  to   = module.eks.aws_iam_role_policy_attachment.cluster["arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"]
}

moved {
  from = module.client-a-staging.aws_eks_cluster.main
  to   = module.eks.aws_eks_cluster.this
}

moved {
  from = module.client-a-staging.aws_iam_role.eks_nodes
  to   = module.eks.aws_iam_role.node
}

moved {
  from = module.client-a-staging.aws_iam_role_policy_attachment.eks_worker_node_policy
  to   = module.eks.aws_iam_role_policy_attachment.node["arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"]
}

moved {
  from = module.client-a-staging.aws_iam_role_policy_attachment.eks_cni_policy
  to   = module.eks.aws_iam_role_policy_attachment.node["arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"]
}

moved {
  from = module.client-a-staging.aws_iam_role_policy_attachment.ecr_read_only
  to   = module.eks.aws_iam_role_policy_attachment.node["arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"]
}

moved {
  from = module.client-a-staging.aws_eks_node_group.main
  to   = module.eks.aws_eks_node_group.this
}

# ---- RDS (instance itself excluded — see header) ---------------------------

moved {
  from = module.client-a-staging.aws_db_subnet_group.main
  to   = module.rds.aws_db_subnet_group.this
}

moved {
  from = module.client-a-staging.aws_security_group.rds
  to   = module.rds.aws_security_group.this
}
