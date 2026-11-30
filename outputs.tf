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
