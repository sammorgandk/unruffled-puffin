# Client-wide values shared by every environment of client-a.
# Loaded with -var-file=../client.tfvars (see Makefile / CI). Environment
# specific values live in <env>/terraform.tfvars and override nothing here —
# the two files are disjoint by convention.

client_name = "client-a"
region      = "us-east-1"

# Human-break-glass role allowed to administer (not use) the client's CMK.
key_admin_role_arns = [
  "arn:aws:iam::111111111111:role/security-kms-admin",
]
