output "cloudtrail_bucket" {
  description = "Name of the bucket that holds the CloudTrail logs."
  value       = module.baseline.cloudtrail_bucket
}
