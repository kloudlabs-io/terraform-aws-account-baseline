output "cloudtrail_arn" {
  description = "ARN of the multi-Region trail."
  value       = aws_cloudtrail.this.arn
}

output "cloudtrail_bucket" {
  description = "Name of the bucket that holds the CloudTrail logs."
  value       = aws_s3_bucket.cloudtrail.id
}

output "cloudtrail_kms_key_arn" {
  description = "ARN of the KMS key that encrypts the CloudTrail logs."
  value       = aws_kms_key.cloudtrail.arn
}

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector in the provider's Region."
  value       = aws_guardduty_detector.this.id
}

output "guardduty_detector_ids" {
  description = "IDs of the GuardDuty detectors, by Region, including the provider's Region."
  value       = local.guardduty_detector_ids
}

output "budget_name" {
  description = "Name of the monthly cost budget."
  value       = aws_budgets_budget.monthly.name
}

output "alerts_topic_arn" {
  description = "ARN of the alerts topic, for alarm actions. Null unless `create_alerts_topic` is true."
  value       = one(aws_sns_topic.alerts[*].arn)
}

output "alerts_kms_key_arn" {
  description = "ARN of the KMS key that encrypts the alerts topic. Null unless `create_alerts_topic` is true."
  value       = one(aws_kms_key.alerts[*].arn)
}

output "snapshot_target_tags" {
  description = "Tags that opt a volume in to the daily snapshots. Null unless `enable_daily_snapshots` is true."
  value       = var.enable_daily_snapshots ? var.snapshot_target_tags : null
}

output "patch_scan_target_tag" {
  description = "Tag that opts an instance in to the patch scan. Null unless `enable_patch_scan` is true."
  value       = var.enable_patch_scan ? var.patch_scan_target_tag : null
}
