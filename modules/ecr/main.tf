resource "aws_ecr_repository" "this" {
  name = var.name

  # IMMUTABLE is the backstop for the tagging scheme: a tag, once pushed,
  # cannot be re-pointed. `latest` therefore cannot exist as a moving target,
  # and a concurrent push of an existing tag fails instead of overwriting.
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  # Images may contain PHI-adjacent config baked at build time; encrypt with
  # the build account's CMK rather than the AES-256 default.
  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = var.kms_key_arn
  }

  tags = merge(var.tags, {
    Name = var.name
  })
}

# ---------------------------------------------------------------------------
# Lifecycle policy. Rules are built from inputs so the long-term repo and the
# dev repo share one module with different retention.
# ---------------------------------------------------------------------------

locals {
  lifecycle_rules = concat(
    [
      {
        rulePriority = 10
        description  = "Expire untagged images after ${var.untagged_expiry_days} days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.untagged_expiry_days
        }
        action = { type = "expire" }
      },
    ],
    var.pr_image_keep_count == null ? [] : [
      {
        rulePriority = 20
        description  = "Keep only the last ${var.pr_image_keep_count} pr-* images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["pr-"]
          countType     = "imageCountMoreThan"
          countNumber   = var.pr_image_keep_count
        }
        action = { type = "expire" }
      },
    ],
    var.tagged_expiry_days == null ? [] : [
      {
        rulePriority = 30
        description  = "Expire any image after ${var.tagged_expiry_days} days (dev repositories only)"
        selection = {
          tagStatus   = "any"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.tagged_expiry_days
        }
        action = { type = "expire" }
      },
    ],
  )
}

resource "aws_ecr_lifecycle_policy" "this" {
  repository = aws_ecr_repository.this.name
  policy     = jsonencode({ rules = local.lifecycle_rules })
}

# ---------------------------------------------------------------------------
# Repository policy: cross-account PULL for the client clusters. Push is
# granted on the CI role's IAM policy, not here, so this policy can be read
# as "who may consume these images".
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "pull" {
  count = length(var.pull_principal_arns) > 0 ? 1 : 0

  statement {
    sid    = "CrossAccountPull"
    effect = "Allow"
    actions = [
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchCheckLayerAvailability",
    ]
    principals {
      type        = "AWS"
      identifiers = var.pull_principal_arns
    }
  }
}

resource "aws_ecr_repository_policy" "pull" {
  count      = length(var.pull_principal_arns) > 0 ? 1 : 0
  repository = aws_ecr_repository.this.name
  policy     = data.aws_iam_policy_document.pull[0].json
}
