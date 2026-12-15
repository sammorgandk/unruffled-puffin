# client-a / staging — environment-specific values.
# Values marked (legacy) are carried over unchanged from the flat layout so
# the state migration does not force replacements.

environment = "staging"
account_id  = "111111111111" # placeholder — client-a staging account

# Network (legacy)
vpc_cidr             = "10.0.0.0/16"
azs                  = ["us-east-1a", "us-east-1b"]
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24"]

# EKS (legacy sizing)
eks_version             = "1.27"
eks_node_instance_types = ["t3.medium"]
eks_node_min_size       = 1
eks_node_max_size       = 4
eks_node_desired_size   = 2

# RDS (legacy sizing). Major-only engine version avoids drift when RDS applies
# minor upgrades; the instance currently runs 14.7.
rds_engine_version          = "14"
rds_instance_class          = "db.t3.micro"
rds_allocated_storage       = 20
rds_multi_az                = false # staging: availability is not a compliance control
rds_backup_retention_period = 7
rds_deletion_protection     = true

# EKS endpoint. Legacy clusters exposed the API server publicly to 0.0.0.0/0.
# Public access is kept during migration but CIDR-restricted; flipping to
# private-only is a follow-up that needs VPN/bastion access in place first.
eks_endpoint_public_access       = true
eks_endpoint_public_access_cidrs = ["203.0.113.0/24"] # placeholder: corporate VPN egress
