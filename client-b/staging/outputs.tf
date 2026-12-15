output "vpc_id" {
  value = aws_vpc.main.id
}

output "eks_endpoint" {   # note: client-a calls this "eks_cluster_endpoint" — inconsistent
  value = aws_eks_cluster.main.endpoint
}

output "db_host" {   # note: client-a calls this "rds_endpoint" — inconsistent
  value = aws_db_instance.main.address
}
