output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of public subnets, ordered by AZ."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of private subnets, ordered by AZ."
  value       = aws_subnet.private[*].id
}

output "private_subnet_cidrs" {
  description = "CIDRs of private subnets, ordered by AZ."
  value       = aws_subnet.private[*].cidr_block
}

output "nat_gateway_public_ip" {
  description = "Public IP of the NAT gateway (for allow-listing egress)."
  value       = aws_eip.nat.public_ip
}
