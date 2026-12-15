variable "identifier" {
  description = "RDS instance identifier. Changing it replaces the instance; keep legacy identifiers when migrating."
  type        = string
}

variable "engine_version" {
  description = "PostgreSQL version. Prefer a major-only value (e.g. \"15\") so auto minor upgrades do not create plan drift."
  type        = string
}

variable "instance_class" {
  type = string
}

variable "allocated_storage" {
  description = "Initial storage in GiB."
  type        = number
}

variable "max_allocated_storage" {
  description = "Storage autoscaling ceiling in GiB. 0 disables autoscaling."
  type        = number
  default     = 0
}

variable "multi_az" {
  type    = bool
  default = true
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Private subnet IDs spanning at least two AZs."
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security groups permitted to reach PostgreSQL (typically the EKS cluster security group)."
  type        = list(string)
  default     = []
}

variable "allowed_cidr_blocks" {
  description = "CIDRs permitted to reach PostgreSQL. Prefer security groups; use only for bastions/VPN."
  type        = list(string)
  default     = []
}

variable "kms_key_arn" {
  description = "Client CMK for storage, Performance Insights, and the Secrets Manager secret."
  type        = string
}

variable "port" {
  type    = number
  default = 5432
}

variable "db_name" {
  type    = string
  default = "appdb"
}

variable "username" {
  type    = string
  default = "postgres"
}

variable "backup_retention_period" {
  description = "Days of automated backups. Floor of 7 for PHI data."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 7 && var.backup_retention_period <= 35
    error_message = "backup_retention_period must be between 7 and 35 days for regulated data."
  }
}

variable "backup_window" {
  type    = string
  default = "03:00-04:00"
}

variable "maintenance_window" {
  type    = string
  default = "sun:04:30-sun:05:30"
}

variable "deletion_protection" {
  type    = bool
  default = true
}

variable "subnet_group_name" {
  description = "Override for the subnet group name (legacy-name preservation). Defaults to <identifier>-db-subnet-group."
  type        = string
  default     = null
}

variable "security_group_name" {
  description = "Override for the security group name (legacy-name preservation). Defaults to <identifier>-rds-sg."
  type        = string
  default     = null
}

variable "secret_name" {
  description = "Secrets Manager secret name. Defaults to <identifier>/master."
  type        = string
  default     = null
}

# ---- Added in v1.1.0 ------------------------------------------------------

variable "enabled_cloudwatch_logs_exports" {
  description = "Log types exported to CloudWatch. A CMK-encrypted log group is pre-created for each."
  type        = list(string)
  default     = ["postgresql", "upgrade"]
}

variable "log_retention_in_days" {
  description = "Retention for the exported log groups."
  type        = number
  default     = 90
}

variable "secret_recovery_window_in_days" {
  type    = number
  default = 30
}

variable "tags" {
  description = "Additional tags applied to all resources."
  type        = map(string)
  default     = {}
}
