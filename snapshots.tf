# Optional daily EBS snapshots of every volume in the Region tagged with
# var.snapshot_target_tags (Backup = daily by default). Volumes opt in by tag,
# so hosts and other modules only need to set the tag.

data "aws_iam_policy_document" "dlm_assume" {
  count = var.enable_daily_snapshots ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["dlm.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "dlm" {
  count = var.enable_daily_snapshots ? 1 : 0

  name               = coalesce(var.dlm_role_name, "${var.name}-dlm")
  assume_role_policy = data.aws_iam_policy_document.dlm_assume[0].json
}

resource "aws_iam_role_policy_attachment" "dlm" {
  count = var.enable_daily_snapshots ? 1 : 0

  role       = aws_iam_role.dlm[0].name
  policy_arn = "arn:${data.aws_partition.this.partition}:iam::aws:policy/service-role/AWSDataLifecycleManagerServiceRole"
}

resource "aws_dlm_lifecycle_policy" "daily" {
  count = var.enable_daily_snapshots ? 1 : 0

  # Descriptions allow only letters, digits, spaces, hyphens and underscores
  description        = "Daily snapshots with ${var.snapshot_retention_count}-day retention"
  execution_role_arn = aws_iam_role.dlm[0].arn
  state              = "ENABLED"

  policy_details {
    resource_types = ["VOLUME"]
    target_tags    = var.snapshot_target_tags

    schedule {
      name      = "daily"
      copy_tags = true

      create_rule {
        interval      = 24
        interval_unit = "HOURS"
        times         = [var.snapshot_time]
      }

      retain_rule {
        count = var.snapshot_retention_count
      }
    }
  }
}
