variable "client_name" {
  description = "Client identifier, e.g. client-a. Used in the alias and Name tag."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.client_name))
    error_message = "client_name must be lowercase alphanumeric with hyphens."
  }
}

variable "environment" {
  description = "Environment identifier, e.g. staging or production."
  type        = string
}

variable "region" {
  description = "Region the key lives in; used to scope kms:ViaService conditions."
  type        = string
}

variable "key_admin_role_arns" {
  description = "IAM role ARNs that may administer (but not use) the key."
  type        = list(string)
  default     = []
}

variable "key_user_role_arns" {
  description = "IAM role ARNs that may use the key for encrypt/decrypt. Typically EKS cluster + node roles and application roles."
  type        = list(string)
  default     = []
}

variable "via_services" {
  description = "AWS services permitted to use the key on behalf of callers in this account (kms:ViaService)."
  type        = list(string)
  default     = ["rds", "ec2", "eks", "secretsmanager", "logs"]
}

variable "deletion_window_in_days" {
  description = "Waiting period before a scheduled key deletion takes effect. Kept at the maximum for PHI keys."
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "deletion_window_in_days must be between 7 and 30."
  }
}

variable "tags" {
  description = "Additional tags applied to all resources."
  type        = map(string)
  default     = {}
}
