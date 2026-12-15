# Note: this file was added later — originally there were no outputs at all.
# private_subnet_ids was added when client-a/production needed it.

output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}
