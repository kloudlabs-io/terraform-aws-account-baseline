output "cloudtrail_bucket" {
  description = "Name of the bucket that holds the CloudTrail logs."
  value       = module.baseline.cloudtrail_bucket
}

output "alerts_topic_arn" {
  description = "ARN of the alerts topic, for CloudWatch alarm actions."
  value       = module.baseline.alerts_topic_arn
}
