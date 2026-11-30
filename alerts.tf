# Optional SNS topic for the account's alerts, such as CloudWatch alarms.
#
# CloudWatch can't publish to a topic encrypted with the AWS-managed
# alias/aws/sns key, so the topic has its own customer-managed key, whose
# policy lets CloudWatch in this account use it.

locals {
  alerts_topic_name = coalesce(var.alerts_topic_name, "${var.name}-alerts")
}

data "aws_iam_policy_document" "alerts_key" {
  count = var.create_alerts_topic ? 1 : 0

  statement {
    sid       = "AccountAdministration"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:${data.aws_partition.this.partition}:iam::${local.account_id}:root"]
    }
  }

  statement {
    sid       = "CloudWatchAlarms"
    actions   = ["kms:Decrypt", "kms:GenerateDataKey*"]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

resource "aws_kms_key" "alerts" {
  count = var.create_alerts_topic ? 1 : 0

  description         = "SNS alerts for ${var.name}"
  enable_key_rotation = true
  policy              = data.aws_iam_policy_document.alerts_key[0].json
}

resource "aws_kms_alias" "alerts" {
  count = var.create_alerts_topic ? 1 : 0

  name          = "alias/${local.alerts_topic_name}"
  target_key_id = aws_kms_key.alerts[0].key_id
}

resource "aws_sns_topic" "alerts" {
  count = var.create_alerts_topic ? 1 : 0

  name              = local.alerts_topic_name
  kms_master_key_id = aws_kms_key.alerts[0].arn
}

# Email subscriptions stay pending until the link in the confirmation email
# is clicked
resource "aws_sns_topic_subscription" "alerts_email" {
  for_each = var.create_alerts_topic ? toset(var.alerts_emails) : toset([])

  topic_arn = aws_sns_topic.alerts[0].arn
  protocol  = "email"
  endpoint  = each.value
}
