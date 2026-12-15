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
  description = "Build account. Used for assume_role and as an allowed_account_ids guard."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "account_id must be a 12-digit AWS account ID."
  }
}

variable "deploy_role_name" {
  type    = string
  default = "terraform-deployer"
}

variable "key_admin_role_arns" {
  type    = list(string)
  default = []
}

variable "pull_principal_arns" {
  description = "Node roles of every client cluster allowed to pull from the long-term repositories."
  type        = list(string)
}

variable "dev_tagged_expiry_days" {
  description = "Whole-repository expiry for the PR-build repository."
  type        = number
  default     = 14
}

variable "dev_pr_image_keep_count" {
  description = "Cap on pr-* images retained in the PR-build repository."
  type        = number
  default     = 200
}
