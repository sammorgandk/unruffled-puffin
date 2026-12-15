# ---- Identity (client.tfvars + terraform.tfvars) --------------------------

variable "client_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "region" {
  type = string
}

variable "account_id" {
  description = "AWS account this environment lives in. Used for assume_role and as an allowed_account_ids guard."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "account_id must be a 12-digit AWS account ID."
  }
}

variable "deploy_role_name" {
  description = "Role Terraform assumes in the target account."
  type        = string
  default     = "terraform-deployer"
}

variable "key_admin_role_arns" {
  type    = list(string)
  default = []
}

# ---- Network --------------------------------------------------------------

variable "vpc_cidr" {
  type = string
}

variable "azs" {
  type = list(string)
}

variable "public_subnet_cidrs" {
  type = list(string)
}

variable "private_subnet_cidrs" {
  type = list(string)
}

# ---- EKS ------------------------------------------------------------------

variable "eks_version" {
  type = string
}

variable "eks_node_instance_types" {
  type = list(string)
}

variable "eks_node_min_size" {
  type = number
}

variable "eks_node_max_size" {
  type = number
}

variable "eks_node_desired_size" {
  type = number
}

variable "eks_endpoint_public_access" {
  type    = bool
  default = false
}

variable "eks_endpoint_public_access_cidrs" {
  type    = list(string)
  default = []
}

# ---- RDS ------------------------------------------------------------------

variable "rds_engine_version" {
  type = string
}

variable "rds_instance_class" {
  type = string
}

variable "rds_allocated_storage" {
  type = number
}

variable "rds_max_allocated_storage" {
  type    = number
  default = 0
}

variable "rds_multi_az" {
  type = bool
}

variable "rds_backup_retention_period" {
  type    = number
  default = 7
}

variable "rds_deletion_protection" {
  type    = bool
  default = true
}
