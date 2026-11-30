# Security baseline for an AWS account. Regional settings apply to the
# provider's Region; CloudTrail covers every Region.

data "aws_caller_identity" "this" {}

data "aws_region" "this" {}

data "aws_partition" "this" {}

locals {
  account_id = data.aws_caller_identity.this.account_id
}

resource "aws_ebs_encryption_by_default" "this" {
  enabled = true
}

resource "aws_ec2_instance_metadata_defaults" "this" {
  http_tokens = "required"

  # 2 (the default) lets containers on the host reach IMDS
  http_put_response_hop_limit = var.imds_hop_limit
}

resource "aws_s3_account_public_access_block" "this" {
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_guardduty_detector" "this" {
  enable = true
}

# Instance-type and right-sizing recommendations. Free; it needs a CloudWatch
# agent memory metric to account for memory. Turn it off where the
# organization's management account enrolls member accounts instead.
resource "aws_computeoptimizer_enrollment_status" "this" {
  count = var.enable_compute_optimizer ? 1 : 0

  status = "Active"
}
