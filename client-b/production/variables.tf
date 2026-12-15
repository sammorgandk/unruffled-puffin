variable "aws_region" {
  default = "us-east-1"
}

variable "db_password" {
  description = "RDS master password"
  type        = string
  sensitive   = true
}

# unused, was going to parameterize node sizes but never did
variable "eks_instance_type" {
  default = "t3.large"
}
