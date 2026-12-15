# client-b / production — environment-specific values.

environment = "production"
account_id  = "444444444444" # placeholder — client-b production account

# Network (legacy)
vpc_cidr             = "10.11.0.0/16"
azs                  = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.11.1.0/24", "10.11.2.0/24"]
private_subnet_cidrs = ["10.11.3.0/24", "10.11.4.0/24"]

# EKS (legacy sizing)
eks_version             = "1.28"
eks_node_instance_types = ["t3.large"]
eks_node_min_size       = 2
eks_node_max_size       = 8
eks_node_desired_size   = 3

# RDS (legacy sizing; instance currently runs 15.2)
rds_engine_version          = "15"
rds_instance_class          = "db.t3.medium"
rds_allocated_storage       = 100
rds_max_allocated_storage   = 500
rds_multi_az                = true
rds_backup_retention_period = 14
rds_deletion_protection     = true

# EKS endpoint. Legacy clusters exposed the API server publicly to 0.0.0.0/0.
# Public access is kept during migration but CIDR-restricted; flipping to
# private-only is a follow-up that needs VPN/bastion access in place first.
eks_endpoint_public_access       = true
eks_endpoint_public_access_cidrs = ["203.0.113.0/24"] # placeholder: corporate VPN egress
