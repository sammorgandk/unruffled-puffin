output "key_arn" {
  description = "ARN of the CMK. Pass this to every resource that stores client data."
  value       = aws_kms_key.this.arn
}

output "key_id" {
  description = "Key ID of the CMK."
  value       = aws_kms_key.this.key_id
}

output "alias_name" {
  description = "Alias name (alias/<client>-<env>-data)."
  value       = aws_kms_alias.this.name
}
