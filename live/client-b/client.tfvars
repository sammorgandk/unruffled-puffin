# Client-wide values shared by every environment of client-b.
# Loaded with -var-file=../client.tfvars (see Makefile / CI).

client_name = "client-b"
region      = "us-east-1"

key_admin_role_arns = [
  "arn:aws:iam::333333333333:role/security-kms-admin",
]
