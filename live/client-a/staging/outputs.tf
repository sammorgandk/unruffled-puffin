# Output names are identical across every live/ root so tooling can read them
# generically (the legacy roots used eks_endpoint / db_host / rds_endpoint
# interchangeably).

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "kms_key_arn" {
  value = module.kms.key_arn
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "eks_oidc_provider_arn" {
  value = module.eks.oidc_provider_arn
}

output "rds_endpoint" {
  value = module.rds.endpoint
}

output "rds_port" {
  value = module.rds.port
}

output "rds_master_secret_arn" {
  value = module.rds.master_secret_arn
}
