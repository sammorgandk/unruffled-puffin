# "shared" is not a client: it is the build account that produces container
# images every client pulls. It gets the same root-module layout so the same
# Makefile, CI job and review rules apply to it.

client_name = "shared"
region      = "us-east-1"

key_admin_role_arns = [
  "arn:aws:iam::555555555555:role/security-kms-admin",
]
