# Client A — state migration from the flat layout

**Status: designed and statically verified, not executed.** No AWS environment
was available. Resource addresses below were derived from the legacy code at
tag `baseline`; confirm each with `terraform state list` before relying on it.
The `moved`-block mechanics (re-addressing out of a removed module, flat →
indexed, module → module) were verified locally with the `null` provider.

## What makes this non-trivial

Two migrations are stacked:

| Problem | Cause | Tool |
|---|---|---|
| Every resource changes address (`aws_vpc.main` → `module.vpc.aws_vpc.this`) | Refactor into modules | `moved` blocks (`staging/moved.tf`, `production/moved.tf`) — declarative, reviewed in PR |
| Four environments share **one** state file | Legacy `setup.tf` wrapped each env in a module call in a single root | `terraform state mv -state-out` — `moved` blocks cannot cross state files |
| RDS must become encrypted | `storage_encrypted` is ForceNew | Snapshot → encrypted copy → restore → `terraform import`. **Not** a `moved` block |

## Pre-requisites

- Terraform ≥ 1.3 (moved blocks need ≥ 1.1; the repo floor is 1.3).
- Per-environment state buckets, lock tables and `terraform-state` /
  `terraform-deployer` roles exist in accounts `111111111111` (staging) and
  `222222222222` (production). Bootstrapping those is a separate, one-time
  stack and out of scope here.
- A change window. EKS node groups will be replaced (launch template
  attachment) and RDS will be cut over; both are user-visible.

## Step 0 — Freeze and baseline

```bash
# In the legacy root (the directory containing setup.tf)
terraform init
terraform plan -out=baseline.tfplan           # MUST be "No changes". If not, fix drift first.
terraform state list > legacy-state-list.txt   # reference for the address mapping
```

Disable the legacy CI apply job. Nobody applies from the old root again.

## Step 1 — Back up

```bash
terraform state pull > legacy-$(date +%Y%m%dT%H%M%S).tfstate
aws s3 cp legacy-*.tfstate s3://my-terraform-state-bucket/backups/
aws s3api get-bucket-versioning --bucket my-terraform-state-bucket   # confirm Enabled
```

## Step 2 — Split the monolithic state

One command per environment moves the whole legacy module into a fresh local
state file **keeping its legacy addresses**. Re-addressing happens later, in
code, via `moved` blocks — so the split is mechanical and reviewable.

```bash
terraform state pull > legacy.tfstate
cp legacy.tfstate legacy.pre-split.tfstate

terraform state mv -state=legacy.tfstate -state-out=client-a-staging.tfstate \
  module.client-a-staging module.client-a-staging

terraform state mv -state=legacy.tfstate -state-out=client-a-production.tfstate \
  module.client-a-production module.client-a-production

# Client B is migrated the same way in its own change (same mechanics).
# Until then, remove the client-a module blocks from setup.tf so the legacy
# root no longer plans to recreate them.
```

Sanity check: `terraform state list -state=client-a-staging.tfstate` should
contain only `module.client-a-staging.*` and `legacy.tfstate` should no longer
contain any `client-a` addresses.

## Step 3 — Seed the new backends

```bash
cd live/client-a/staging
terraform init -input=false                 # new, empty backend
terraform state push ../../../client-a-staging.tfstate
terraform state list                         # expect legacy addresses (module.client-a-staging.*)
```

Repeat for `production`. `state push` into an empty backend needs no `-force`.
If the backend is *not* empty, stop — something else wrote to it.

## Step 4 — RDS: the resource that cannot be moved

Enabling `storage_encrypted` on an existing instance forces replacement. If
the instance were in state when `apply` ran, Terraform would destroy it.

```bash
# 4a. Stop managing the unencrypted instance so it cannot be destroyed.
terraform state rm module.client-a-staging.aws_db_instance.main

# 4b. Create the CMK first — the snapshot copy needs it.
terraform apply -target=module.kms -var-file=../client.tfvars

# 4c. Encrypted copy and restore (AWS CLI; downtime for staging, DMS or
#     logical replication for production to shrink the cutover window).
aws rds create-db-snapshot --db-instance-identifier client-a-staging-postgres \
  --db-snapshot-identifier client-a-staging-pre-encrypt
aws rds wait db-snapshot-available --db-snapshot-identifier client-a-staging-pre-encrypt

aws rds copy-db-snapshot --source-db-snapshot-identifier client-a-staging-pre-encrypt \
  --target-db-snapshot-identifier client-a-staging-pre-encrypt-cmk \
  --kms-key-id alias/client-a-staging-data
aws rds wait db-snapshot-available --db-snapshot-identifier client-a-staging-pre-encrypt-cmk

aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier client-a-staging-postgres-enc \
  --db-snapshot-identifier client-a-staging-pre-encrypt-cmk \
  --db-subnet-group-name client-a-staging-db-subnet-group \
  --vpc-security-group-ids <existing rds sg id> \
  --db-instance-class db.t3.micro --no-publicly-accessible

# 4d. Cut over: stop writers, final sync if using replication, then swap names.
#     Renaming changes the endpoint hostname; apps must read it from the
#     Secrets Manager secret the rds module creates, not a hard-coded host.
aws rds modify-db-instance --db-instance-identifier client-a-staging-postgres \
  --new-db-instance-identifier client-a-staging-postgres-old --apply-immediately
aws rds modify-db-instance --db-instance-identifier client-a-staging-postgres-enc \
  --new-db-instance-identifier client-a-staging-postgres --apply-immediately

# 4e. Hand the encrypted instance to the new module.
terraform import module.rds.aws_db_instance.this client-a-staging-postgres
```

Keep `client-a-staging-postgres-old` (stopped) for the agreed retention period,
then delete it with a final snapshot.

## Step 5 — Plan, and gate on the plan

```bash
terraform plan -var-file=../client.tfvars -out=migrate.tfplan
terraform show -json migrate.tfplan \
  | jq -r '.resource_changes[] | select(.change.actions | index("delete")) | .address'
```

Expected plan shape (staging):

| Category | Expected | Notes |
|---|---|---|
| Moved | 24 | one line per `moved` block |
| Create | KMS key + alias, EKS log group, OIDC provider, launch template, CSI role/policy/grant/addon, RDS SG rules, Secrets Manager secret + version, `random_password` | all net-new compliance resources |
| Update in place | EKS `encryption_config`, logging, endpoint CIDRs; subnet `map_public_ip_on_launch` + tags; RDS password, PI, log exports, backups, deletion protection; tag normalisation | — |
| **Replace** | `module.eks.aws_eks_node_group.this` | launch template attachment is ForceNew |
| Destroy | **none other than the node group** | **hard gate** |

The `jq` output must list exactly `module.eks.aws_eks_node_group.this` and
nothing else. CI enforces the same rule: a plan containing a delete fails
unless the PR carries the `allow-destroy` label and the addresses are listed
in the PR description.

### Known replacement / verification risks

- **Node group replacement** is destroy-then-create (same name). For
  production, do it in two PRs: first add a second node group with a new
  `node_group_name`, drain, then remove the old one.
- **EKS `encryption_config`** on an existing cluster: AWS supports enabling
  it in place and it is irreversible. I believe the 4.x provider performs an
  in-place `AssociateEncryptionConfig`; if the plan shows replacement instead,
  stop and pin a provider minor that does not.
- **`aws_eip.vpc = true`** is deprecated; a warning, not a change.
- **Legacy inline SG rules.** The legacy SG had inline `ingress`/`egress`
  blocks; the module manages rules as `aws_security_group_rule` resources.
  After the move the old CIDR ingress and `0.0.0.0/0` egress rules become
  unmanaged, not removed. Delete them manually after confirming the new
  SG-sourced rule carries traffic, or import them first and let the plan
  remove them.
- **Public endpoint CIDR.** `eks_endpoint_public_access_cidrs` is a
  placeholder; set it to the real VPN egress or `kubectl` access breaks at
  apply.
- **Old passwords are in git history** (`CHANGEME_supersecret123`,
  `anotherBadPassword99!`). The migration rotates them (Terraform sets the
  generated password on import); treat the rotation as mandatory, not the
  history rewrite.

## Step 6 — Apply, verify, clean up

```bash
terraform apply migrate.tfplan
terraform plan -var-file=../client.tfvars        # MUST be "No changes"
```

- Confirm `aws rds describe-db-instances` shows `StorageEncrypted: true` with
  the client CMK; `aws eks describe-cluster` shows `encryptionConfig`; node
  volumes show `Encrypted: true`.
- After both Client A environments and both Client B environments are
  migrated: delete the `moved.tf` files in a follow-up PR (Terraform no longer
  needs them once every state has been updated), remove `setup.tf`, and
  lifecycle the legacy bucket after the retention period.

## Fallback

If `moved` blocks are unavailable (Terraform < 1.1) or the mapping proves
wrong, the same mapping runs imperatively, one line per resource:

```bash
terraform state mv 'module.client-a-staging.aws_vpc.main' 'module.vpc.aws_vpc.this'
# … one per row in moved.tf
```

Same end state, but un-reviewed and not idempotent — which is why `moved` is
the primary path.
