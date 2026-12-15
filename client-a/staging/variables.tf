variable "aws_region" {
  default = "us-east-1"
}

variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

# not actually used anywhere — leftover from a refactor attempt
variable "cluster_name" {
  default = "client-a-staging"
}

variable "db_password" {
  description = "RDS master password"
  type        = string
  default     = "CHANGEME_supersecret123"
}
