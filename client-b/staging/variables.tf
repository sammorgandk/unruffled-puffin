variable "aws_region" {
  default = "us-east-1"
}

variable "vpc_cidr" {
  default = "10.10.0.0/16"
}

variable "db_password" {
  description = "RDS password"
  default     = "anotherBadPassword99!"
}

# copied from client-a, never used
variable "cluster_name" {
  default = "client-b-staging"
}
