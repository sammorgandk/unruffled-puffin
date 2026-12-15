# State migration: legacy layout -> module layout (client-a / production).
#
# See staging/moved.tf for the full rationale. Production differs in two ways:
#
#   1. The VPC was already deployed from modules/vpc, so every VPC resource
#      sits under module.client-a-production.module.vpc.* with addresses that
#      are identical to module-vpc v1.0.0. One module-to-module move covers
#      all of them.
#   2. Legacy resource names differ from staging (eks_cluster_role vs
#      eks_cluster, rds_sg vs rds, postgres vs main).
#
# aws_db_instance.postgres is intentionally absent — see MIGRATION.md step 4.

# ---- VPC: whole module in one move ----------------------------------------

moved {
  from = module.client-a-production.module.vpc
  to   = module.vpc
}

# ---- EKS -------------------------------------------------------------------

moved {
  from = module.client-a-production.aws_iam_role.eks_cluster_role
  to   = module.eks.aws_iam_role.cluster
}

moved {
  from = module.client-a-production.aws_iam_role_policy_attachment.eks_cluster_policy
  to   = module.eks.aws_iam_role_policy_attachment.cluster["arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"]
}

moved {
  from = module.client-a-production.aws_eks_cluster.main
  to   = module.eks.aws_eks_cluster.this
}

moved {
  from = module.client-a-production.aws_iam_role.eks_node_role
  to   = module.eks.aws_iam_role.node
}

moved {
  from = module.client-a-production.aws_iam_role_policy_attachment.eks_worker_node_policy
  to   = module.eks.aws_iam_role_policy_attachment.node["arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"]
}

moved {
  from = module.client-a-production.aws_iam_role_policy_attachment.eks_cni_policy
  to   = module.eks.aws_iam_role_policy_attachment.node["arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"]
}

moved {
  from = module.client-a-production.aws_iam_role_policy_attachment.ecr_read_only
  to   = module.eks.aws_iam_role_policy_attachment.node["arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"]
}

moved {
  from = module.client-a-production.aws_eks_node_group.main
  to   = module.eks.aws_eks_node_group.this
}

# ---- RDS (instance itself excluded — see header) ---------------------------

moved {
  from = module.client-a-production.aws_db_subnet_group.postgres
  to   = module.rds.aws_db_subnet_group.this
}

moved {
  from = module.client-a-production.aws_security_group.rds_sg
  to   = module.rds.aws_security_group.this
}
