variable "name" {
  description = "Name prefix for all resources (e.g. client-a-staging)."
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR block."
  type        = string

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "cidr_block must be a valid IPv4 CIDR."
  }
}

variable "azs" {
  description = "Availability zones. Subnet N is placed in azs[N]."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2
    error_message = "At least two availability zones are required (EKS and Multi-AZ RDS both need two)."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDRs for public subnets, one per AZ."
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDRs for private subnets, one per AZ."
  type        = list(string)
}

variable "cluster_name" {
  description = "If set, subnets receive the kubernetes.io/cluster and role tags EKS uses for load balancer discovery."
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional tags applied to all resources."
  type        = map(string)
  default     = {}
}
