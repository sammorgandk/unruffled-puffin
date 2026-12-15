output "cluster_name" {
  description = "EKS cluster name."
  value       = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  description = "API server endpoint."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64 CA bundle for kubeconfig."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_security_group_id" {
  description = "EKS-managed cluster security group. Nodes and pods (VPC CNI) send traffic from this group; use it as the RDS ingress source."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "oidc_provider_arn" {
  description = "IAM OIDC provider ARN for IRSA."
  value       = aws_iam_openid_connect_provider.this.arn
}

output "cluster_role_arn" {
  description = "Control-plane IAM role ARN — add to the CMK's key users."
  value       = aws_iam_role.cluster.arn
}

output "node_role_arn" {
  description = "Worker node IAM role ARN — add to the CMK's key users."
  value       = aws_iam_role.node.arn
}

output "ebs_csi_role_arn" {
  description = "EBS CSI driver IRSA role ARN. Key access is granted by aws_kms_grant inside this module; do NOT add it to the CMK key policy (dependency cycle)."
  value       = aws_iam_role.ebs_csi.arn
}
