locals {
  subnet_group_name   = coalesce(var.subnet_group_name, "${var.identifier}-db-subnet-group")
  security_group_name = coalesce(var.security_group_name, "${var.identifier}-rds-sg")
  secret_name         = coalesce(var.secret_name, "${var.identifier}/master")
}

resource "aws_db_subnet_group" "this" {
  name       = local.subnet_group_name
  subnet_ids = var.subnet_ids

  tags = merge(var.tags, {
    Name = local.subnet_group_name
  })
}

# Ingress is from security groups, not CIDRs. That removes the class of bug
# where the legacy client-b/production rule was widened to 0-65535 on the
# whole VPC CIDR "temporarily".
resource "aws_security_group" "this" {
  name        = local.security_group_name
  description = "PostgreSQL ingress for ${var.identifier}"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = local.security_group_name
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group_rule" "ingress_sg" {
  for_each                 = toset(var.allowed_security_group_ids)
  type                     = "ingress"
  security_group_id        = aws_security_group.this.id
  from_port                = var.port
  to_port                  = var.port
  protocol                 = "tcp"
  source_security_group_id = each.value
  description              = "PostgreSQL from ${each.value}"
}

resource "aws_security_group_rule" "ingress_cidr" {
  count             = length(var.allowed_cidr_blocks) > 0 ? 1 : 0
  type              = "ingress"
  security_group_id = aws_security_group.this.id
  from_port         = var.port
  to_port           = var.port
  protocol          = "tcp"
  cidr_blocks       = var.allowed_cidr_blocks
  description       = "PostgreSQL from allow-listed CIDRs"
}

# RDS initiates no outbound connections that matter here; keep egress closed
# rather than the legacy 0.0.0.0/0.
resource "aws_security_group_rule" "egress_none" {
  type              = "egress"
  security_group_id = aws_security_group.this.id
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["127.0.0.1/32"]
  description       = "No egress"
}

# RDS creates its CloudWatch log groups itself — unencrypted — unless they
# already exist. Pre-create them with the CMK (same pattern as module-eks).
resource "aws_cloudwatch_log_group" "exports" {
  for_each          = toset(var.enabled_cloudwatch_logs_exports)
  name              = "/aws/rds/instance/${var.identifier}/${each.value}"
  retention_in_days = var.log_retention_in_days
  kms_key_id        = var.kms_key_arn
  tags              = var.tags
}

# Encryption in transit. rds.force_ssl is a static parameter: on an existing
# instance it applies at the next reboot / maintenance window.
resource "aws_db_parameter_group" "this" {
  name_prefix = "${var.identifier}-"
  family      = "postgres${split(".", var.engine_version)[0]}"
  description = "Force TLS for ${var.identifier}"

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }

  tags = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

# ---------------------------------------------------------------------------
# Master credential — generated, never committed, stored CMK-encrypted.
# ---------------------------------------------------------------------------

resource "random_password" "master" {
  length           = 32
  special          = true
  override_special = "!#$%^&*()-_=+[]{}<>:?" # excludes / @ " and space, which RDS rejects
}

resource "aws_secretsmanager_secret" "master" {
  name                    = local.secret_name
  description             = "Master credentials for ${var.identifier}"
  kms_key_id              = var.kms_key_arn
  recovery_window_in_days = var.secret_recovery_window_in_days
  tags                    = var.tags
}

resource "aws_secretsmanager_secret_version" "master" {
  secret_id = aws_secretsmanager_secret.master.id
  secret_string = jsonencode({
    engine   = "postgres"
    host     = aws_db_instance.this.address
    port     = aws_db_instance.this.port
    dbname   = aws_db_instance.this.db_name
    username = aws_db_instance.this.username
    password = random_password.master.result
  })
}

resource "aws_db_instance" "this" {
  identifier     = var.identifier
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class
  port           = var.port

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"

  # Encryption at rest — contractual requirement, not configurable.
  storage_encrypted = true
  kms_key_id        = var.kms_key_arn

  db_name  = var.db_name
  username = var.username
  password = random_password.master.result

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  parameter_group_name   = aws_db_parameter_group.this.name
  publicly_accessible    = false

  multi_az                = var.multi_az
  backup_retention_period = var.backup_retention_period
  backup_window           = var.backup_window
  maintenance_window      = var.maintenance_window
  copy_tags_to_snapshot   = true
  deletion_protection     = var.deletion_protection

  skip_final_snapshot       = false
  final_snapshot_identifier = "${var.identifier}-final"

  auto_minor_version_upgrade = true
  apply_immediately          = false

  performance_insights_enabled    = true
  performance_insights_kms_key_id = var.kms_key_arn
  enabled_cloudwatch_logs_exports = var.enabled_cloudwatch_logs_exports

  iam_database_authentication_enabled = true

  tags = merge(var.tags, {
    Name = var.identifier
  })

  depends_on = [aws_cloudwatch_log_group.exports]
}
