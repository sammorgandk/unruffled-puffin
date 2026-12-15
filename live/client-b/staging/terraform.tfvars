# client-b / staging — environment-specific values.

environment = "staging"
account_id  = "333333333333" # placeholder — client-b staging account

# Network (legacy)
vpc_cidr             = "10.10.0.0/16"
azs                  = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.10.1.0/24", "10.10.2.0/24"]
private_subnet_cidrs = ["10.10.3.0/24", "10.10.4.0/24"]

# EKS (legacy sizing)
eks_version             = "1.28"
eks_node_instance_types = ["t3.medium"]
eks_node_min_size       = 1
eks_node_max_size       = 4
eks_node_desired_size   = 2

# RDS (legacy sizing; instance currently runs 15.2)
rds_engine_version          = "15"
rds_instance_class          = "db.t3.small"
rds_allocated_storage       = 20
rds_multi_az                = false
rds_backup_retention_period = 7
rds_deletion_protection     = true

# EKS endpoint. Legacy clusters exposed the API server publicly to 0.0.0.0/0.
# Public access is kept during migration but CIDR-restricted; flipping to
# private-only is a follow-up that needs VPN/bastion access in place first.
eks_endpoint_public_access       = true
eks_endpoint_public_access_cidrs = ["203.0.113.0/24"] # placeholder: corporate VPN egress
