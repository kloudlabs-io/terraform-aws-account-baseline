# Apply the baseline to the account that the provider's credentials reach.
# Replace the values below with your own.

provider "aws" {
  region = "eu-central-1"
}

module "baseline" {
  source = "../.."

  name          = "example-dev"
  budget_limit  = 100
  budget_emails = ["aws-alerts@example.com"]

  budget_actual_threshold   = 80
  budget_forecast_threshold = 100

  imds_hop_limit                       = 2
  cloudtrail_retention_days            = 365
  cloudtrail_noncurrent_retention_days = 30

  enable_compute_optimizer = true

  create_alerts_topic = true
  alerts_topic_name   = "example-dev-alerts"
  alerts_emails       = ["aws-alerts@example.com"]

  enable_daily_snapshots   = true
  snapshot_target_tags     = { Backup = "daily" }
  snapshot_time            = "03:00"
  snapshot_retention_count = 7
  dlm_role_name            = "example-dev-dlm"

  enable_patch_scan           = true
  patch_scan_target_tag       = { key = "PatchScan", value = "daily" }
  patch_scan_schedule         = "cron(0 2 * * ? *)"
  patch_scan_association_name = "patch-scan-daily"
}
