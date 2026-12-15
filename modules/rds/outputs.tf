output "endpoint" {
  description = "Hostname of the instance."
  value       = aws_db_instance.this.address
}

output "port" {
  value = aws_db_instance.this.port
}

output "db_name" {
  value = aws_db_instance.this.db_name
}

output "security_group_id" {
  description = "Security group attached to the instance."
  value       = aws_security_group.this.id
}

output "master_secret_arn" {
  description = "Secrets Manager ARN holding the master credentials. Grant applications kms:Decrypt on the CMK and secretsmanager:GetSecretValue on this ARN."
  value       = aws_secretsmanager_secret.master.arn
}

output "instance_arn" {
  value = aws_db_instance.this.arn
}
