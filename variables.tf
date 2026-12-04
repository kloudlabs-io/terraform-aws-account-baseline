variable "name" {
  description = "Account name. Names the trail, its KMS key alias, its bucket (`<name>-cloudtrail-<account ID>`) and the budget (`<name>-monthly`)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$", var.name))
    error_message = "Use 3 to 32 lowercase letters, digits and hyphens, starting and ending with a letter or digit, so the bucket name stays valid."
  }
}

variable "budget_limit" {
  description = "Monthly cost budget in USD."
  type        = number

  validation {
    condition     = var.budget_limit > 0
    error_message = "The budget limit must be greater than 0."
  }
}

variable "budget_emails" {
  description = "Email addresses that get the budget alerts."
  type        = list(string)

  validation {
    condition     = length(var.budget_emails) > 0 && length(var.budget_emails) <= 10
    error_message = "Give between 1 and 10 addresses; AWS Budgets allows at most 10 email subscribers per notification."
  }
}

variable "budget_actual_threshold" {
  description = "Alert when actual spend passes this percentage of the budget."
  type        = number
  default     = 80
}

variable "budget_forecast_threshold" {
  description = "Alert when forecast spend passes this percentage of the budget."
  type        = number
  default     = 100
}

variable "imds_hop_limit" {
  description = "Default IMDSv2 response hop limit for new instances in the Region. 2 lets containers on an instance reach IMDS; 1 doesn't."
  type        = number
  default     = 2

  validation {
    condition     = var.imds_hop_limit >= 1 && var.imds_hop_limit <= 64
    error_message = "The hop limit must be between 1 and 64."
  }
}

variable "cloudtrail_retention_days" {
  description = "Days to keep CloudTrail log files before they expire."
  type        = number
  default     = 365
}

variable "cloudtrail_noncurrent_retention_days" {
  description = "Days to keep noncurrent versions of CloudTrail log files."
  type        = number
  default     = 30
}

variable "enable_compute_optimizer" {
  description = "Enroll the account in AWS Compute Optimizer. Turn off where the organization's management account enrolls member accounts instead."
  type        = bool
  default     = true
}

variable "create_alerts_topic" {
  description = "Create an SNS topic for the account's alerts, encrypted with its own KMS key that CloudWatch alarms can use."
  type        = bool
  default     = false
}

variable "alerts_topic_name" {
  description = "Name of the alerts topic; its KMS key alias is `alias/<topic name>`. Defaults to `<name>-alerts`."
  type        = string
  default     = null
}

variable "alerts_emails" {
  description = "Email addresses subscribed to the alerts topic. Each must confirm the subscription from the email AWS sends."
  type        = list(string)
  default     = []
}

variable "enable_daily_snapshots" {
  description = "Create a Data Lifecycle Manager policy that snapshots every volume tagged with `snapshot_target_tags` once a day."
  type        = bool
  default     = false
}

variable "snapshot_target_tags" {
  description = "Tags that opt a volume in to the daily snapshots."
  type        = map(string)
  default     = { Backup = "daily" }
}

variable "snapshot_time" {
  description = "Time of day (UTC, HH:MM) the daily snapshots start."
  type        = string
  default     = "03:00"

  validation {
    condition     = can(regex("^([01][0-9]|2[0-3]):[0-5][0-9]$", var.snapshot_time))
    error_message = "Use HH:MM, in UTC."
  }
}

variable "snapshot_retention_count" {
  description = "Number of daily snapshots to keep per volume."
  type        = number
  default     = 7

  validation {
    condition     = var.snapshot_retention_count >= 1 && var.snapshot_retention_count <= 1000
    error_message = "Keep between 1 and 1000 snapshots."
  }
}

variable "dlm_role_name" {
  description = "Name of the IAM role Data Lifecycle Manager uses. Defaults to `<name>-dlm`."
  type        = string
  default     = null
}

variable "enable_patch_scan" {
  description = "Create a daily Patch Manager compliance scan (`AWS-RunPatchBaseline`, Operation = Scan) of instances tagged with `patch_scan_target_tag`."
  type        = bool
  default     = false
}

variable "patch_scan_target_tag" {
  description = "Tag that opts an instance in to the patch scan."
  type = object({
    key   = string
    value = string
  })
  default = {
    key   = "PatchScan"
    value = "daily"
  }
}

variable "patch_scan_schedule" {
  description = "Schedule of the patch scan, as a cron or rate expression in UTC."
  type        = string
  default     = "cron(0 2 * * ? *)"
}

variable "patch_scan_association_name" {
  description = "Name of the State Manager association that runs the scan."
  type        = string
  default     = "patch-scan-daily"
}

variable "guardduty_regions" {
  description = "Regions to run a GuardDuty detector in. The provider's Region always gets one, listed or not."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for r in var.guardduty_regions : can(regex("^[a-z]{2}(-[a-z]+)+-[0-9]+$", r))])
    error_message = "Each entry must be a Region name, such as eu-central-1."
  }
}

variable "guardduty_disabled_features" {
  description = "GuardDuty protection plans to turn off in every detector the module manages, such as `S3_DATA_EVENTS` or `EBS_MALWARE_PROTECTION`. The default, `[]`, keeps GuardDuty's defaults, which turn most plans on."
  type        = set(string)
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for f in var.guardduty_disabled_features : can(regex("^[A-Z0-9_]+$", f))])
    error_message = "Each entry must be a GuardDuty feature name, such as S3_DATA_EVENTS."
  }
}
