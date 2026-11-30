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
