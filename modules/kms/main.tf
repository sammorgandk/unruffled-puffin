data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition

  # The AutoScaling service-linked role must be able to use the key, or
  # managed node groups backed by CMK-encrypted EBS volumes fail to launch
  # instances (the ASG cannot decrypt the root volume on behalf of the node).
  autoscaling_slr_arn = "arn:${local.partition}:iam::${local.account_id}:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling"
}

data "aws_iam_policy_document" "key" {
  # 1. Account root retains full control. Without this statement the key
  #    becomes unmanageable if every listed admin role is deleted.
  statement {
    sid       = "RootAccountAdmin"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }
  }

  # 2. Designated administrators manage the key but cannot use it for
  #    crypto operations — separation of duties.
  dynamic "statement" {
    for_each = length(var.key_admin_role_arns) > 0 ? [1] : []
    content {
      sid    = "KeyAdministrators"
      effect = "Allow"
      actions = [
        "kms:Create*", "kms:Describe*", "kms:Enable*", "kms:List*", "kms:Put*",
        "kms:Update*", "kms:Revoke*", "kms:Disable*", "kms:Get*", "kms:Delete*",
        "kms:TagResource", "kms:UntagResource", "kms:ScheduleKeyDeletion",
        "kms:CancelKeyDeletion",
      ]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = var.key_admin_role_arns
      }
    }
  }

  # 3. Designated IAM roles (EKS cluster/node roles, app roles) may use the
  #    key for data-plane crypto operations only.
  dynamic "statement" {
    for_each = length(var.key_user_role_arns) > 0 ? [1] : []
    content {
      sid    = "KeyUsers"
      effect = "Allow"
      actions = [
        "kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*",
        "kms:GenerateDataKey*", "kms:DescribeKey",
      ]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = var.key_user_role_arns
      }
    }
  }

  # 4. Key users may create grants, but only on behalf of an AWS service
  #    (this is how EBS/RDS attach the key to a volume or instance).
  dynamic "statement" {
    for_each = length(var.key_user_role_arns) > 0 ? [1] : []
    content {
      sid       = "KeyUsersGrantsForAWSResources"
      effect    = "Allow"
      actions   = ["kms:CreateGrant", "kms:ListGrants", "kms:RevokeGrant"]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = var.key_user_role_arns
      }
      condition {
        test     = "Bool"
        variable = "kms:GrantIsForAWSResource"
        values   = ["true"]
      }
    }
  }

  # 5. AWS services in *this* account/region may use the key, but only when
  #    the call arrives via the listed service endpoints. kms:ViaService
  #    prevents the key being used from any other service or region.
  statement {
    sid    = "AllowServiceUseViaService"
    effect = "Allow"
    actions = [
      "kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*",
      "kms:GenerateDataKey*", "kms:DescribeKey", "kms:CreateGrant",
    ]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["*"]
    }
    condition {
      test     = "StringEquals"
      variable = "kms:CallerAccount"
      values   = [local.account_id]
    }
    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = [for s in var.via_services : "${s}.${var.region}.amazonaws.com"]
    }
  }

  # 6. AutoScaling SLR for CMK-encrypted node volumes (see locals above).
  statement {
    sid       = "AutoScalingServiceLinkedRole"
    effect    = "Allow"
    actions   = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = [local.autoscaling_slr_arn]
    }
  }

  statement {
    sid       = "AutoScalingServiceLinkedRoleGrants"
    effect    = "Allow"
    actions   = ["kms:CreateGrant"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = [local.autoscaling_slr_arn]
    }
    condition {
      test     = "Bool"
      variable = "kms:GrantIsForAWSResource"
      values   = ["true"]
    }
  }

  # 7. CloudWatch Logs needs to use the key for encrypted log groups
  #    (EKS control-plane logs, VPC flow logs, RDS log exports).
  statement {
    sid    = "CloudWatchLogs"
    effect = "Allow"
    actions = [
      "kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*",
      "kms:GenerateDataKey*", "kms:DescribeKey",
    ]
    resources = ["*"]
    principals {
      type        = "Service"
      identifiers = ["logs.${var.region}.amazonaws.com"]
    }
    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:${local.partition}:logs:${var.region}:${local.account_id}:log-group:*"]
    }
  }
}

resource "aws_kms_key" "this" {
  description             = "CMK for ${var.client_name}/${var.environment} data at rest (PHI/PII)"
  deletion_window_in_days = var.deletion_window_in_days
  enable_key_rotation     = true
  multi_region            = false
  policy                  = data.aws_iam_policy_document.key.json

  tags = merge(var.tags, {
    Name = "${var.client_name}-${var.environment}-data"
  })
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.client_name}-${var.environment}-data"
  target_key_id = aws_kms_key.this.key_id
}
