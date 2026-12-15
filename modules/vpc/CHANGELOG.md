# module-vpc changelog

## v1.0.0

First tagged release. Compared with the unversioned `modules/vpc` that
`client-a/production` consumed by relative path:

- Added `versions.tf` (Terraform >= 1.3, AWS ~> 4.0).
- Added input validation (`cidr_block`, at least two `azs`).
- Added optional `cluster_name` input; when set, subnets carry the
  `kubernetes.io/cluster/<name>` and `kubernetes.io/role/*` discovery tags.
- Public subnets set `map_public_ip_on_launch = true`.
- NAT EIP is tagged and depends on the IGW (prevents an allocation race).
- Added outputs `vpc_cidr_block`, `private_subnet_cidrs`, `nat_gateway_public_ip`.
- **Removed** the dead `enable_flow_logs` variable that was declared but never
  wired to anything. No consumer set it, so no behaviour changes.

Resource addresses are unchanged from the legacy module, so moving a consumer
from `source = "../../modules/vpc"` to this tag is a no-op plan.
