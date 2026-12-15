# GitHub OIDC → AWS trust policies

The pipelines hold **no long-lived AWS credentials**. Each job presents a
GitHub-issued OIDC token to STS and receives short-lived credentials for one
role. Which role a job can get is decided by the role's *trust policy*, not by
anything in the workflow file — so a mis-edited workflow cannot widen its own
access.

Every account that trusts GitHub needs the provider registered once:

```hcl
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  # Required by the API. Since mid-2023 AWS validates GitHub's certificate
  # chain against trusted root CAs and ignores this value for this issuer;
  # keep it populated for providers that still check it. (Believed current;
  # not re-verified for this exercise.)
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}
```

## Conditions, and why both are needed

| Claim | Condition | What it stops |
|---|---|---|
| `aud` | `StringEquals token.actions.githubusercontent.com:aud = sts.amazonaws.com` | A token minted for *another* audience (e.g. a different cloud, or a custom audience a fork requested) being replayed against AWS. `aws-actions/configure-aws-credentials` requests this audience by default. |
| `sub` | `StringEquals` / `StringLike` on `repo:<org>/<repo>:<context>` | Any other repository, and any other context (branch, tag, environment, PR) within this repository. **Without a `sub` condition, every GitHub repository on the internet can assume the role.** |

The `sub` format depends on how the job runs:

| Job | `sub` claim |
|---|---|
| Job with `environment:` set | `repo:ORG/REPO:environment:NAME` (the environment form **replaces** the ref form) |
| Push to a branch, no environment | `repo:ORG/REPO:ref:refs/heads/BRANCH` |
| Push of a tag, no environment | `repo:ORG/REPO:ref:refs/tags/TAG` |
| `pull_request` event | `repo:ORG/REPO:pull_request` |

This is why `terraform.yml` sets `environment:` on both plan and apply jobs: it
makes the subject carry the `<client>-<env>` name, which is the only thing
the client account's role will accept.

## `terraform-deployer` — one per client/environment account

Account `333333333333` (client-b / staging) shown; each account's role names
its own environment and nothing else.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "GitHubActionsClientBStagingOnly",
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::333333333333:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:sammorgandk/unruffled-puffin:environment:client-b-staging"
        }
      }
    }
  ]
}
```

Consequences:

- A `plan`/`apply` job for `live/client-a/staging` runs under environment
  `client-a-staging`; its token's `sub` does not match, STS refuses, and the
  job fails at `configure-aws-credentials` — before `terraform init`.
- A PR from a fork never has `environment:` approval (GitHub Environments
  require the deploying branch/reviewer rules), so it cannot obtain the
  subject either.
- The role additionally needs a **permissions policy** and should carry a
  **permissions boundary** that denies `iam:*` on the state/deployer roles
  themselves and `kms:ScheduleKeyDeletion` on the client CMK. Terraform
  needs broad rights to manage a VPC/EKS/RDS stack; the boundary is where
  the blast radius is capped. Not reproduced here.
- The state role (`terraform-state`, referenced from `backend "s3"`) is a
  separate role the deployer may assume, scoped to the one bucket and lock
  table. Separating them means a compromised deployer in staging cannot
  read production's state.

## `gha-ecr-push-api` — build account `555555555555`

Only `main` and release tags may push to the long-term repository. PR builds
push to `api-dev` with a second, narrower role (not shown; same shape with
`sub = repo:example-org/api:pull_request`).

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "GitHubActionsApiMainAndReleaseTags",
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::555555555555:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": [
            "repo:example-org/api:ref:refs/heads/main",
            "repo:example-org/api:ref:refs/tags/v*"
          ]
        }
      }
    }
  ]
}
```

Permissions policy for that role (identity side; the repository policy in
`modules/ecr` covers the *pull* side for client clusters):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "Login",
      "Effect": "Allow",
      "Action": "ecr:GetAuthorizationToken",
      "Resource": "*"
    },
    {
      "Sid": "PushToApiOnly",
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:CompleteLayerUpload",
        "ecr:InitiateLayerUpload",
        "ecr:PutImage",
        "ecr:UploadLayerPart",
        "ecr:DescribeImages",
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer"
      ],
      "Resource": "arn:aws:ecr:us-east-1:555555555555:repository/api"
    }
  ]
}
```

`DescribeImages` is what the idempotent "tag exists → reuse digest" step in
`build-publish.yml` uses. Note the deliberate absence of
`ecr:BatchDeleteImage` and `ecr:PutImageTagMutability`: CI cannot delete an
image or flip the repository back to mutable tags.

## What the clusters need to pull

Node roles already carry `AmazonEC2ContainerRegistryReadOnly`, which grants
`ecr:GetAuthorizationToken` and the three pull actions on `*`. Cross-account
pull additionally requires the **repository policy** in the build account to
name the node role (see `live/shared/build/terraform.tfvars`). The images are
KMS-encrypted with the build account's CMK; ECR performs the decryption as a
service using a grant it holds, so the pulling principal needs no KMS
permission. *(Believed correct per ECR's encryption documentation; not
exercised here.)*
