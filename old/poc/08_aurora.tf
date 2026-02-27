locals {
  aurora_pg = merge(var.aurora_pg, {
    cluster_name = var.aurora_pg.use_name_short_for_resource_name ? var.aurora_pg.cluster_name_short : "${var.common.prefix}${var.aurora_pg.resource_prefix}${var.aurora_pg.cluster_name_short}${var.common.suffix}"
  })
}

# [RDS (Relational Database Service)]
# Provides a DB subnet group resource for Aurora PostgreSQL cluster.
# Aurora PostgreSQLクラスターが使用するサブネットグループ。プライベートサブネットに配置してインターネットからの直接アクセスを防止する。

resource "aws_db_subnet_group" "aurora_pg" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/db_subnet_group

  # (Required) The name of the DB subnet group.
  name = "${local.aurora_pg.cluster_name}-subnet-group"

  # (Optional) The description of the DB subnet group.
  description = "Subnet group for Aurora PostgreSQL cluster ${local.aurora_pg.cluster_name}"

  # (Required) A list of VPC subnet IDs.
  subnet_ids = [for subnet in aws_subnet.private : subnet.id]

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.aurora_pg.cluster_name}-subnet-group"
    NameShort = "aurora-pg-subnet-group"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides an RDS cluster parameter group resource for Aurora PostgreSQL cluster-level configuration.
# Aurora PostgreSQLクラスターレベルのパラメータグループ。クラスター全体に適用される設定を管理する。

resource "aws_rds_cluster_parameter_group" "aurora_pg" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rds_cluster_parameter_group

  # (Required) The name of the cluster parameter group.
  name = "${local.aurora_pg.cluster_name}-cluster-params"

  # (Required) The family of the DB cluster parameter group.
  family = "aurora-postgresql16"

  # (Optional) The description of the DB cluster parameter group.
  description = "Cluster parameter group for Aurora PostgreSQL cluster ${local.aurora_pg.cluster_name}"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.aurora_pg.cluster_name}-cluster-params"
    NameShort = "aurora-pg-cluster-params"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# Provides a DB parameter group resource for Aurora PostgreSQL instance-level configuration.
# Aurora PostgreSQLインスタンスレベルのパラメータグループ。個別インスタンスに適用される設定を管理する。

resource "aws_db_parameter_group" "aurora_pg" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/db_parameter_group

  # (Required) The name of the DB parameter group.
  name = "${local.aurora_pg.cluster_name}-instance-params"

  # (Required) The family of the DB parameter group.
  family = "aurora-postgresql16"

  # (Optional) The description of the DB parameter group.
  description = "Instance parameter group for Aurora PostgreSQL instances in ${local.aurora_pg.cluster_name}"

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.aurora_pg.cluster_name}-instance-params"
    NameShort = "aurora-pg-instance-params"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [CloudWatch Logs]
# Provides a CloudWatch Log Group resource for Aurora PostgreSQL cluster logs.
# Aurora PostgreSQLクラスターのログを収集・保持するCloudWatchロググループ。

resource "aws_cloudwatch_log_group" "aurora_pg" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group

  # (Optional, Forces new resource) The name of the log group.
  name = "/aws/rds/cluster/${local.aurora_pg.cluster_name}/postgresql"

  # (Optional) Specifies the number of days you want to retain log events. Default is 0 (never expire).
  retention_in_days = var.aurora_pg.log_retention_days

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "/aws/rds/cluster/${local.aurora_pg.cluster_name}/postgresql"
    NameShort = "aurora-pg-logs"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}

# [RDS (Relational Database Service)]
# Provides an Aurora PostgreSQL cluster resource for managed relational database.
# マネージドリレーショナルデータベースのAurora PostgreSQLクラスター。高可用性・自動フェイルオーバー・自動バックアップに対応。

resource "aws_rds_cluster" "aurora_pg" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rds_cluster

  # (Optional, Forces new resource) The cluster identifier.
  cluster_identifier = local.aurora_pg.cluster_name

  # (Required) The name of the database engine to be used for this DB cluster. Valid values: aurora-postgresql.
  engine = "aurora-postgresql"

  # (Optional) The database engine version.
  engine_version = var.aurora_pg.engine_version

  # (Optional) The database engine mode. Valid values: provisioned, serverless.
  engine_mode = "provisioned"

  # (Optional) Name for an automatically created database on cluster creation.
  database_name = var.aurora_pg.database_name

  # (Required unless a global_cluster_identifier or replication_source_identifier is provided) Username for the master DB user.
  master_username = var.aurora_pg.master_username

  # (Optional) Whether to automatically manage the master user password with AWS Secrets Manager.
  manage_master_user_password = true

  # (Optional) Port on which the DB accepts connections.
  port = var.aurora_pg.port

  # (Optional) A DB subnet group to associate with this DB instance.
  db_subnet_group_name = aws_db_subnet_group.aurora_pg.name

  # (Optional) List of VPC security groups to associate with the Cluster.
  vpc_security_group_ids = [aws_security_group.aurora.id]

  # (Optional) A cluster parameter group to associate with the cluster.
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.aurora_pg.name

  # (Optional) A DB parameter group to associate with instances.
  db_instance_parameter_group_name = aws_db_parameter_group.aurora_pg.name

  # (Optional) The daily time range during which automated backups are created. UTC.
  backup_retention_period = var.aurora_pg.backup_retention_period

  # (Optional) The daily time range during which automated backups are created.
  preferred_backup_window = var.aurora_pg.preferred_backup_window

  # (Optional) The weekly time range during which system maintenance can occur. UTC.
  preferred_maintenance_window = var.aurora_pg.preferred_maintenance_window

  # (Optional) Specifies whether any cluster modifications are applied immediately. Default is false.
  apply_immediately = var.common.env != "prod"

  # (Optional) If the DB cluster should have deletion protection enabled.
  deletion_protection = lookup(var.aurora_pg.deletion_protection, var.common.env == "prod" ? "prod" : "non-prod", false)

  # (Optional) Determines whether a final DB snapshot is created before the cluster is deleted.
  skip_final_snapshot = lookup(var.aurora_pg.skip_final_snapshot, var.common.env == "prod" ? "prod" : "non-prod", true)

  # (Optional) The identifier of the final snapshot on deletion.
  final_snapshot_identifier = "${local.aurora_pg.cluster_name}-final-snapshot"

  # (Optional) Specifies whether to copy all tags from the cluster to snapshots.
  copy_tags_to_snapshot = true

  # (Optional) Specifies whether the DB cluster is encrypted.
  storage_encrypted = true

  # (Optional) Specifies whether or not to enable IAM database authentication.
  iam_database_authentication_enabled = true

  # (Optional) List of log types to export to CloudWatch Logs.
  enabled_cloudwatch_logs_exports = ["postgresql"]

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = local.aurora_pg.cluster_name
    NameShort = var.aurora_pg.cluster_name_short
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"],
      availability_zones
    ]
  }

  depends_on = [aws_cloudwatch_log_group.aurora_pg]
}

# Provides Aurora PostgreSQL cluster instance resources.
# Aurora PostgreSQLクラスターのインスタンス。読み書きを処理するコンピューティングリソース。

resource "aws_rds_cluster_instance" "aurora_pg" {
  # refs: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rds_cluster_instance
  for_each = { for idx in range(var.aurora_pg.instance.count) : "instance-${idx}" => idx }

  # (Required) The identifier for the RDS instance.
  identifier = "${local.aurora_pg.cluster_name}-${each.value}"

  # (Required) The identifier of the aws_rds_cluster in which to launch this instance.
  cluster_identifier = aws_rds_cluster.aurora_pg.id

  # (Required) The name of the database engine.
  engine = aws_rds_cluster.aurora_pg.engine

  # (Optional) The database engine version.
  engine_version = aws_rds_cluster.aurora_pg.engine_version

  # (Required) The instance class to use.
  instance_class = var.aurora_pg.instance.instance_class

  # (Optional) A DB subnet group to associate with this DB instance.
  db_subnet_group_name = aws_db_subnet_group.aurora_pg.name

  # (Optional) A DB parameter group to associate with this instance.
  db_parameter_group_name = aws_db_parameter_group.aurora_pg.name

  # (Optional) Specifies whether any database modifications are applied immediately. Default is false.
  apply_immediately = var.common.env != "prod"

  # (Optional) Indicates that minor engine upgrades will be applied automatically during the maintenance window. Default is true.
  auto_minor_version_upgrade = true

  # (Optional) Specifies whether to copy all tags from the instance to snapshots.
  copy_tags_to_snapshot = true

  # (Optional) Bool to control if instance is publicly accessible. Default is false.
  publicly_accessible = false

  # (Optional) Default 0. Failover Priority setting on instance level. The reader who has lower tier has higher priority to get promoted to writer.
  promotion_tier = each.value

  # (Optional) A map of tags to assign to the resource.
  tags = {
    Name      = "${local.aurora_pg.cluster_name}-${each.value}"
    NameShort = "aurora-pg-${each.value}"
  }

  lifecycle {
    ignore_changes = [
      tags["CreatedAt"],
      tags["CreatedDate"]
    ]
  }
}
