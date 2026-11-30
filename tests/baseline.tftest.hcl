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
