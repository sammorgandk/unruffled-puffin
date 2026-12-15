output "kms_key_arn" {
  value = module.kms.key_arn
}

output "ecr_api_repository_url" {
  description = "Set as the image prefix in the application repo's build-publish.yml."
  value       = module.ecr_api.repository_url
}

output "ecr_api_repository_arn" {
  description = "Scope the gha-ecr-push-api role's identity policy to this ARN."
  value       = module.ecr_api.repository_arn
}

output "ecr_api_dev_repository_url" {
  value = module.ecr_api_dev.repository_url
}

output "ecr_api_dev_repository_arn" {
  value = module.ecr_api_dev.repository_arn
}
