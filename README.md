# Multi-client AWS infrastructure

Terraform for two enterprise clients, each with isolated AWS environments
running a VPC, an EKS cluster and a PostgreSQL RDS instance. Both clients
handle PHI/PII, so every byte at rest is encrypted with a customer-managed KMS
key that belongs to that client alone.

- **Design rationale and tradeoffs:** [`DECISIONS.md`](DECISIONS.md)
- **Original exercise brief:** [`docs/EXERCISE.md`](docs/EXERCISE.md)
- **State migration runbook:** [`live/client-a/MIGRATION.md`](live/client-a/MIGRATION.md)

> **Nothing here has been applied.** No AWS credentials or real environment
> were available. All account IDs, role ARNs and CIDRs are placeholders.
> "Verified" in this repository means `terraform init`/`validate` or a local
> `null`-provider experiment — never a `plan` or `apply` against AWS.

## Layout

```
modules/                   Module DEVELOPMENT. Source of truth; HEAD is "unreleased".
  kms/                     Per client/env CMK + key policy
  vpc/                     VPC, subnets, NAT, routing, optional flow logs
  eks/                     Cluster, node group, IRSA, EBS CSI driver
  rds/                     PostgreSQL, Secrets Manager credential, SG rules
  ecr/                     Immutable, CMK-encrypted image repositories
    <each>/                main.tf variables.tf outputs.tf versions.tf CHANGELOG.md

live/                      Client CONFIGURATION. One root module = one state = one account.
  client-a/
    client.tfvars          Client-wide values (name, region, key admins)
    MIGRATION.md           Flat-layout -> module-layout state migration
    staging/
      terraform.tf         Backend (S3 + DynamoDB lock), provider requirements
      providers.tf         assume_role, allowed_account_ids, default_tags
      main.tf              Module calls, each pinned to a release tag
      variables.tf         Typed inputs
      terraform.tfvars     Environment-specific values
      outputs.tf           Identical output names across every root
      moved.tf             State re-addressing (client-a only)
    production/            Same shape
  client-b/
    staging/               + apps/   Kubernetes manifests, image pinned by digest
                           + argocd/ AppProject + Application (the CD boundary)
    production/            Same shape; manual sync, no prune
  shared/
    build/                 Build account: CMK + api / api-dev ECR repositories

.github/workflows/
  policy.yml               fmt, pin policy, module validate, changelog gate, tfsec
  module-release.yml       Publishes a release when a module-*/vX.Y.Z tag is pushed
  terraform.yml            Plan on PR, apply on merge, per-environment OIDC

examples/app-repo/         Pipelines that live in an APPLICATION repo, shown here
  .github/workflows/       build-publish.yml (build, scan, push) + promote.yml (PR)
  .trivyignore.yaml        CVE exceptions; expiry-dated, security-owned

docs/
  EXERCISE.md              The original take-home brief
  oidc-trust-policies.md   Exact IAM trust JSON for every CI role

scripts/check-module-pins.sh   Rejects any unpinned module source under live/
CODEOWNERS                     Review ownership (security, platform, leads)
Makefile                       The one way to run Terraform locally
```

The three separations the layout enforces:

| Separation | Mechanism |
|---|---|
| Reusable code vs client config | `modules/` has no provider or backend; `live/` has no `resource` block |
| Client vs environment config | `live/<client>/client.tfvars` vs `live/<client>/<env>/terraform.tfvars` |
| Module releases vs development | Development on `main`; a release is a git tag; `live/` may consume only tags |

Adding a client is a new directory plus a `client.tfvars`. Adding an
environment is one more directory with its own backend. No shared file
changes, so the structure scales to N clients and M environments.

## Module versioning

A release is an annotated git tag, `module-<name>/vMAJOR.MINOR.PATCH`.
Environments consume tags and nothing else:

```hcl
module "vpc" {
  source = "git::https://github.com/sammorgandk/unruffled-puffin.git//modules/vpc?ref=module-vpc/v1.0.0"
  # ...
}
```

Current releases:

| Tag | Contents |
|---|---|
| `module-kms/v1.0.0` | CMK with rotation, restrictive key policy |
| `module-vpc/v1.0.0` | VPC, subnets, NAT, routing, EKS discovery tags |
| `module-vpc/v1.1.0` | Adds optional `enable_flow_logs` (default `false`) |
| `module-eks/v1.0.0` | Cluster, encrypted nodes, IRSA, EBS CSI |
| `module-eks/v1.0.1` | Fixes a KMS dependency cycle via `aws_kms_grant` |
| `module-rds/v1.0.0` | Encrypted PostgreSQL, generated credential, SG ingress |
| `module-rds/v1.1.0` | Adds CMK-encrypted log groups and `rds.force_ssl` |
| `module-ecr/v1.0.0` | Immutable, scan-on-push, CMK-encrypted repositories |
| `baseline` | The inherited flat layout, before any refactor |

Who is on what, today:

| Environment | vpc | eks | rds | Notes |
|---|---|---|---|---|
| client-a/staging | v1.0.0 | v1.0.1 | v1.1.0 | Pinned back; no flow logs |
| client-a/production | v1.0.0 | v1.0.1 | v1.1.0 | Legacy resource names preserved |
| client-b/staging | **v1.1.0** | v1.0.1 | v1.1.0 | Opted in to flow logs |
| client-b/production | **v1.1.0** | v1.0.1 | v1.1.0 | Opted in to flow logs |

Client A cannot be affected by `module-vpc/v1.1.0` because it does not
reference it. Upgrading is a one-line change to `ref` in one file, reviewed in
its own PR.

### Releasing a new module version

1. Change `modules/<name>/` in a normal PR, including a `## vX.Y.Z` section in
   that module's `CHANGELOG.md` (CI fails the PR without it).
2. After merge, from `main`:
   ```bash
   git tag -a module-vpc/v1.2.0 -m "module-vpc v1.2.0"
   git push origin module-vpc/v1.2.0
   ```
3. `module-release.yml` validates the tagged tree and publishes a GitHub
   Release using the changelog section as its notes.
4. Consumers opt in by bumping `?ref=` in their `live/<client>/<env>/main.tf`.

Semver rules: a new resource with no new required input is a **minor**; a new
required input, a renamed resource address, or a changed default is a
**major**. A major never reaches anyone who has not opted in.

> Tags are mutable in git. Immutability of a release depends on a repository
> **tag protection rule** on `module-*/v*` (platform team only, no delete, no
> force-update) in addition to the release workflow's checks.

## Working in this repository

```bash
make plan  CLIENT=client-b ENV=staging    # init + plan with the right var files
make apply CLIENT=client-b ENV=staging    # applies the saved plan only
make fmt-check                            # terraform fmt -recursive -check
make policy                               # reject unpinned module sources
```

`make` exists so humans and documentation run Terraform the same way —
`-chdir=live/<client>/<env>` plus `-var-file=../client.tfvars`.

Requirements: Terraform >= 1.3, AWS provider ~> 4.0.

## Encryption at rest

One CMK per client per environment (`alias/<client>-<env>-data`) covers:

| Data | Where it is set |
|---|---|
| RDS storage, backups, snapshots | `storage_encrypted` + `kms_key_id` |
| RDS Performance Insights, master credential | `modules/rds` |
| Kubernetes Secrets in etcd | `aws_eks_cluster.encryption_config` |
| Worker node root volumes | Launch template `ebs { encrypted, kms_key_id }` |
| Dynamically provisioned PersistentVolumes | EBS CSI IRSA role + `aws_kms_grant`, plus a `StorageClass` with `encrypted: "true"` |
| Control-plane, RDS and flow logs | Log groups pre-created with `kms_key_id` |
| Container images | ECR `encryption_configuration` |

The key policy separates administrators from users, restricts in-account
service use with `kms:ViaService`, and explicitly grants the AutoScaling
service-linked role — without which nodes with encrypted volumes fail to
launch.

Two settings are **ForceNew**: enabling `storage_encrypted` on an existing RDS
instance, and attaching a launch template to a node group that had none.
Client A's migration handles both — see
[`live/client-a/MIGRATION.md`](live/client-a/MIGRATION.md).

## CI/CD

**Images** (`examples/app-repo/`): test → build locally → SBOM → Trivy scan →
push only on a pass → cosign sign → open a promotion PR. Tags are
`git-<sha12>` on `main` and `v<semver>` on releases; there is no `latest`, and
ECR repositories are immutable. Deployments reference digests, so a running
pod traces back to a commit and a workflow run.

**Infrastructure** (`.github/workflows/terraform.yml`): each
`live/<client>/<env>` maps to a GitHub Environment holding one role ARN, whose
trust policy accepts only that environment's OIDC subject. A job cannot obtain
credentials for an account it is not scoped to. Plans are posted to the PR and
applied from the saved plan file; any plan that deletes a resource fails
without an explicit label.

**Deployments** are pull-based: Argo CD inside each cluster watches one path
and holds no credentials for any other cluster, so no central identity can
reach more than one client's cluster. The `AppProject` restricts source repo,
destination namespace and resource kinds; staging syncs automatically, while
production requires a manual sync.
