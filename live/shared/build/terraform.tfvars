# shared / build — environment-specific values.

environment = "build"
account_id  = "555555555555" # placeholder — shared build account

# Node roles of every client cluster. Names match what module-eks creates
# (or the legacy names preserved in live/client-a/production/main.tf).
pull_principal_arns = [
  "arn:aws:iam::111111111111:role/client-a-staging-eks-node-role",
  "arn:aws:iam::222222222222:role/ClientA-Prod-EKS-NodeRole",
  "arn:aws:iam::333333333333:role/client-b-staging-eks-node-role",
  "arn:aws:iam::444444444444:role/client-b-production-eks-node-role",
]

dev_tagged_expiry_days  = 14
dev_pr_image_keep_count = 200
