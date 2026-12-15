variable "aws_region" {
  default = "us-east-1"
}

variable "db_password" {
  description = "RDS master password — must be supplied at apply time"
  type        = string
  sensitive   = true
}
