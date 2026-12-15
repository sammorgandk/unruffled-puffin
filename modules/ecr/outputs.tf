output "repository_url" {
  description = "<account>.dkr.ecr.<region>.amazonaws.com/<name> — the image prefix CI pushes to."
  value       = aws_ecr_repository.this.repository_url
}

output "repository_arn" {
  description = "Repository ARN; scope the CI push role's IAM policy to this."
  value       = aws_ecr_repository.this.arn
}

output "repository_name" {
  value = aws_ecr_repository.this.name
}
