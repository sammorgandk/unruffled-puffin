variable "name" {
  description = "Repository name, e.g. api or api-dev."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+(?:[._-][a-z0-9]+)*$", var.name))
    error_message = "name must be lowercase alphanumeric, optionally separated by . _ or -."
  }
}

variable "kms_key_arn" {
  description = "CMK used to encrypt image layers at rest."
  type        = string
}

variable "pull_principal_arns" {
  description = "IAM principals (role ARNs or account roots) allowed to pull. Typically each client cluster's node role."
  type        = list(string)
  default     = []
}

variable "untagged_expiry_days" {
  description = "Days after which untagged images (superseded manifests, failed pushes) are expired."
  type        = number
  default     = 7

  validation {
    condition     = var.untagged_expiry_days >= 1
    error_message = "untagged_expiry_days must be at least 1."
  }
}

variable "pr_image_keep_count" {
  description = "Keep only this many images tagged pr-*. null disables the rule (long-term repos never receive pr-* tags)."
  type        = number
  default     = null
}

variable "tagged_expiry_days" {
  description = "Expire ANY image after this many days. Only set on dev repositories; null disables the rule."
  type        = number
  default     = null
}

variable "tags" {
  description = "Additional tags applied to the repository."
  type        = map(string)
  default     = {}
}
