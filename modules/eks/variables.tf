variable "name" {
  description = "Cluster name. Changing this replaces the cluster; keep legacy names when migrating."
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes minor version, e.g. 1.28."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for the control-plane ENIs and worker nodes."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "EKS requires subnets in at least two availability zones."
  }
}

variable "kms_key_arn" {
  description = "Client CMK used for Kubernetes Secrets envelope encryption, node EBS volumes, and the control-plane log group."
  type        = string
}

variable "cluster_role_name" {
  description = "Override for the cluster IAM role name. Set only to preserve a legacy name — aws_eks_cluster.role_arn is ForceNew."
  type        = string
  default     = null
}

variable "node_role_name" {
  description = "Override for the node IAM role name. Set only to preserve a legacy name."
  type        = string
  default     = null
}

variable "node_group_name" {
  description = "Override for the managed node group name. Defaults to <name>-nodes."
  type        = string
  default     = null
}

variable "endpoint_public_access" {
  description = "Expose the API server publicly. Private access is always enabled."
  type        = bool
  default     = false
}

variable "endpoint_public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint when enabled. Never leave at 0.0.0.0/0 for PHI workloads."
  type        = list(string)
  default     = []
}

variable "enabled_cluster_log_types" {
  description = "Control-plane log types shipped to CloudWatch."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "log_retention_in_days" {
  description = "Retention for the control-plane log group."
  type        = number
  default     = 90
}

variable "node_instance_types" {
  description = "Instance types for the managed node group."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_disk_size" {
  description = "Root volume size (GiB) for worker nodes."
  type        = number
  default     = 50
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_min_size" {
  type    = number
  default = 1
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "tags" {
  description = "Additional tags applied to all resources."
  type        = map(string)
  default     = {}
}
