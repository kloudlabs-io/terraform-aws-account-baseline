# Plan-only tests against a mocked AWS provider: no credentials, no API calls.
# Run with `terraform init && terraform test`.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-central-1"
    }
  }

  # The mock would otherwise return a random string, which the KMS key and
  # bucket policy arguments reject as invalid JSON
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
}

variables {
  name          = "example-dev"
  budget_limit  = 100
  budget_emails = ["aws-alerts@example.com"]
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_ebs_encryption_by_default.this.enabled
    error_message = "EBS encryption by default should be on."
  }

  assert {
    condition     = aws_ec2_instance_metadata_defaults.this.http_tokens == "required" && aws_ec2_instance_metadata_defaults.this.http_put_response_hop_limit == 2
    error_message = "IMDSv2 should be required, with a hop limit of 2."
  }

  assert {
    condition = alltrue([
      aws_s3_account_public_access_block.this.block_public_acls,
      aws_s3_account_public_access_block.this.block_public_policy,
      aws_s3_account_public_access_block.this.ignore_public_acls,
      aws_s3_account_public_access_block.this.restrict_public_buckets,
    ])
    error_message = "All four account-level S3 Block Public Access settings should be on."
  }

  assert {
    condition     = aws_guardduty_detector.this.enable
    error_message = "GuardDuty should be enabled."
  }

  # Upgrading from v1.2.0 must not move or recreate the existing detector:
  # it stays at aws_guardduty_detector.this, with nothing else added
  assert {
    condition     = length(aws_guardduty_detector.other) == 0 && length(aws_guardduty_detector_feature.disabled) == 0
    error_message = "Only the provider Region's detector should exist by default, with no feature overrides."
  }

  assert {
    condition     = keys(output.guardduty_detector_ids) == ["eu-central-1"]
    error_message = "guardduty_detector_ids should hold only the provider's Region by default."
  }

  assert {
    condition = (
      aws_cloudtrail.this.name == "example-dev" &&
      aws_cloudtrail.this.is_multi_region_trail &&
      aws_cloudtrail.this.include_global_service_events &&
      aws_cloudtrail.this.enable_log_file_validation
    )
    error_message = "The trail should be multi-Region, with global events and log file validation."
  }

  assert {
    condition     = aws_s3_bucket.cloudtrail.bucket == "example-dev-cloudtrail-111111111111"
    error_message = "The bucket should be named <name>-cloudtrail-<account ID>."
  }

  assert {
    condition     = aws_kms_key.cloudtrail.enable_key_rotation && aws_kms_alias.cloudtrail.name == "alias/example-dev-cloudtrail"
    error_message = "The CloudTrail KMS key should rotate, under alias/<name>-cloudtrail."
  }

  assert {
    condition     = aws_s3_bucket_versioning.cloudtrail.versioning_configuration[0].status == "Enabled"
    error_message = "The CloudTrail bucket should be versioned."
  }

  assert {
    condition = (
      aws_s3_bucket_lifecycle_configuration.cloudtrail.rule[0].expiration[0].days == 365 &&
      aws_s3_bucket_lifecycle_configuration.cloudtrail.rule[0].noncurrent_version_expiration[0].noncurrent_days == 30
    )
    error_message = "Log files should expire after 365 days, noncurrent versions after 30."
  }

  assert {
    condition     = aws_budgets_budget.monthly.name == "example-dev-monthly" && aws_budgets_budget.monthly.limit_amount == "100"
    error_message = "The budget should be <name>-monthly, with the given limit."
  }

  assert {
    condition = (
      length(aws_budgets_budget.monthly.notification) == 2 &&
      alltrue([for n in aws_budgets_budget.monthly.notification : n.subscriber_email_addresses == toset(["aws-alerts@example.com"])]) &&
      anytrue([for n in aws_budgets_budget.monthly.notification : n.notification_type == "ACTUAL" && n.threshold == 80]) &&
      anytrue([for n in aws_budgets_budget.monthly.notification : n.notification_type == "FORECASTED" && n.threshold == 100])
    )
    error_message = "The budget should alert the given addresses at 80% actual and 100% forecast spend."
  }

  assert {
    condition     = length(aws_computeoptimizer_enrollment_status.this) == 1 && aws_computeoptimizer_enrollment_status.this[0].status == "Active"
    error_message = "The account should be enrolled in Compute Optimizer by default."
  }

  assert {
    condition     = length(aws_sns_topic.alerts) == 0 && length(aws_kms_key.alerts) == 0 && length(aws_sns_topic_subscription.alerts_email) == 0
    error_message = "No alerts topic should be created by default."
  }

  assert {
    condition     = output.alerts_topic_arn == null
    error_message = "alerts_topic_arn should be null without a topic."
  }

  assert {
    condition     = length(aws_dlm_lifecycle_policy.daily) == 0 && length(aws_iam_role.dlm) == 0 && length(aws_ssm_association.patch_scan) == 0
    error_message = "Snapshots and the patch scan should be off by default."
  }
}

run "overrides" {
  command = plan

  variables {
    budget_emails                        = ["a@example.com", "b@example.com"]
    budget_actual_threshold              = 50
    budget_forecast_threshold            = 90
    imds_hop_limit                       = 1
    cloudtrail_retention_days            = 730
    cloudtrail_noncurrent_retention_days = 7
  }

  assert {
    condition     = aws_ec2_instance_metadata_defaults.this.http_put_response_hop_limit == 1
    error_message = "imds_hop_limit should set the hop limit."
  }

  assert {
    condition = (
      aws_s3_bucket_lifecycle_configuration.cloudtrail.rule[0].expiration[0].days == 730 &&
      aws_s3_bucket_lifecycle_configuration.cloudtrail.rule[0].noncurrent_version_expiration[0].noncurrent_days == 7
    )
    error_message = "The retention inputs should set the lifecycle rule."
  }

  assert {
    condition = (
      alltrue([for n in aws_budgets_budget.monthly.notification : length(n.subscriber_email_addresses) == 2]) &&
      anytrue([for n in aws_budgets_budget.monthly.notification : n.notification_type == "ACTUAL" && n.threshold == 50]) &&
      anytrue([for n in aws_budgets_budget.monthly.notification : n.notification_type == "FORECASTED" && n.threshold == 90])
    )
    error_message = "The budget inputs should set the alert thresholds and addresses."
  }
}

run "guardduty_regions_and_features" {
  command = plan

  variables {
    # The provider's Region is listed too, and must not get a second detector
    guardduty_regions           = ["eu-central-1", "us-east-1", "us-west-2"]
    guardduty_disabled_features = ["S3_DATA_EVENTS", "EBS_MALWARE_PROTECTION"]
  }

  assert {
    condition     = toset(keys(aws_guardduty_detector.other)) == toset(["us-east-1", "us-west-2"])
    error_message = "Each listed Region other than the provider's should get a detector."
  }

  assert {
    condition     = alltrue([for r, d in aws_guardduty_detector.other : d.region == r && d.enable])
    error_message = "Each extra detector should be enabled, in its own Region."
  }

  assert {
    condition = toset(keys(aws_guardduty_detector_feature.disabled)) == toset([
      "eu-central-1/S3_DATA_EVENTS", "eu-central-1/EBS_MALWARE_PROTECTION",
      "us-east-1/S3_DATA_EVENTS", "us-east-1/EBS_MALWARE_PROTECTION",
      "us-west-2/S3_DATA_EVENTS", "us-west-2/EBS_MALWARE_PROTECTION",
    ])
    error_message = "Each feature should be turned off in each Region, the provider's included."
  }

  assert {
    condition = alltrue([
      for k, f in aws_guardduty_detector_feature.disabled :
      f.status == "DISABLED" && k == "${f.region}/${f.name}"
    ])
    error_message = "Each feature override should be DISABLED, in the Region its key names."
  }

  assert {
    condition     = toset(keys(output.guardduty_detector_ids)) == toset(["eu-central-1", "us-east-1", "us-west-2"])
    error_message = "guardduty_detector_ids should hold every Region with a detector."
  }
}

run "rejects_invalid_guardduty_region" {
  command = plan

  variables {
    guardduty_regions = ["Frankfurt"]
  }

  expect_failures = [var.guardduty_regions]
}

run "rejects_invalid_guardduty_feature" {
  command = plan

  variables {
    guardduty_disabled_features = ["s3 data events"]
  }

  expect_failures = [var.guardduty_disabled_features]
}

run "compute_optimizer_off" {
  command = plan

  variables {
    enable_compute_optimizer = false
  }

  assert {
    condition     = length(aws_computeoptimizer_enrollment_status.this) == 0
    error_message = "enable_compute_optimizer = false should skip the enrollment."
  }
}

run "alerts_topic" {
  command = plan

  variables {
    create_alerts_topic = true
    alerts_emails       = ["a@example.com", "b@example.com"]
  }

  assert {
    condition     = aws_sns_topic.alerts[0].name == "example-dev-alerts" && aws_kms_alias.alerts[0].name == "alias/example-dev-alerts"
    error_message = "The topic should default to <name>-alerts, with a key alias of the same name."
  }

  assert {
    condition     = aws_kms_key.alerts[0].enable_key_rotation
    error_message = "The alerts KMS key should rotate."
  }

  assert {
    condition     = toset(keys(aws_sns_topic_subscription.alerts_email)) == toset(["a@example.com", "b@example.com"])
    error_message = "Each address should get an email subscription, keyed by address."
  }

  assert {
    condition     = alltrue([for s in aws_sns_topic_subscription.alerts_email : s.protocol == "email"])
    error_message = "Subscriptions should use the email protocol."
  }
}

run "alerts_topic_name" {
  command = plan

  variables {
    create_alerts_topic = true
    alerts_topic_name   = "fleet-alerts"
  }

  assert {
    condition     = aws_sns_topic.alerts[0].name == "fleet-alerts" && aws_kms_alias.alerts[0].name == "alias/fleet-alerts"
    error_message = "alerts_topic_name should name the topic and its key alias."
  }

  assert {
    condition     = length(aws_sns_topic_subscription.alerts_email) == 0
    error_message = "No subscriptions should be created without addresses."
  }
}

run "snapshots_and_patch_scan" {
  command = plan

  variables {
    enable_daily_snapshots = true
    enable_patch_scan      = true
  }

  assert {
    condition     = aws_iam_role.dlm[0].name == "example-dev-dlm"
    error_message = "The DLM role should default to <name>-dlm."
  }

  assert {
    condition = (
      aws_dlm_lifecycle_policy.daily[0].description == "Daily snapshots with 7-day retention" &&
      aws_dlm_lifecycle_policy.daily[0].policy_details[0].target_tags == tomap({ Backup = "daily" }) &&
      aws_dlm_lifecycle_policy.daily[0].policy_details[0].schedule[0].create_rule[0].times[0] == "03:00" &&
      aws_dlm_lifecycle_policy.daily[0].policy_details[0].schedule[0].retain_rule[0].count == 7
    )
    error_message = "The DLM policy should snapshot Backup = daily volumes at 03:00 and keep 7."
  }

  assert {
    condition = (
      aws_ssm_association.patch_scan[0].association_name == "patch-scan-daily" &&
      aws_ssm_association.patch_scan[0].parameters["Operation"] == "Scan" &&
      aws_ssm_association.patch_scan[0].targets[0].key == "tag:PatchScan" &&
      aws_ssm_association.patch_scan[0].targets[0].values == tolist(["daily"])
    )
    error_message = "The patch scan should only scan instances tagged PatchScan = daily."
  }
}

run "snapshot_overrides" {
  command = plan

  variables {
    enable_daily_snapshots   = true
    dlm_role_name            = "dlm-lifecycle"
    snapshot_retention_count = 14
    snapshot_target_tags     = { Snapshot = "yes" }
  }

  assert {
    condition = (
      aws_iam_role.dlm[0].name == "dlm-lifecycle" &&
      aws_dlm_lifecycle_policy.daily[0].description == "Daily snapshots with 14-day retention" &&
      aws_dlm_lifecycle_policy.daily[0].policy_details[0].target_tags == tomap({ Snapshot = "yes" })
    )
    error_message = "The snapshot inputs should set the role name, retention and target tags."
  }
}

run "rejects_invalid_snapshot_time" {
  command = plan

  variables {
    snapshot_time = "3am"
  }

  expect_failures = [var.snapshot_time]
}

run "rejects_invalid_name" {
  command = plan

  variables {
    name = "Not_Valid"
  }

  expect_failures = [var.name]
}

run "rejects_no_budget_emails" {
  command = plan

  variables {
    budget_emails = []
  }

  expect_failures = [var.budget_emails]
}

run "rejects_invalid_hop_limit" {
  command = plan

  variables {
    imds_hop_limit = 0
  }

  expect_failures = [var.imds_hop_limit]
}
