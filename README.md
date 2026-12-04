# terraform-aws-account-baseline

Terraform module that applies a security and cost baseline to one AWS account.
Call it from the account's own stack, with an `aws` provider whose credentials reach that account.
For example, a provider that assumes `OrganizationAccountAccessRole` from the management account.

## What it sets up

| Resource                  | Scope       | Setting                                           |
| ------------------------- | ----------- | ------------------------------------------------- |
| EBS encryption by default | Region      | On                                                |
| Instance metadata (IMDS)  | Region      | IMDSv2 required, hop limit 2 by default           |
| S3 Block Public Access    | Account     | All four settings on                              |
| GuardDuty detectors       | Regions     | On; optional extra Regions and plans turned off   |
| CloudTrail                | All Regions | Multi-Region, log file validation, global events  |
| CloudTrail KMS key        | Region      | Customer-managed, rotation on                     |
| CloudTrail bucket         | Account     | Versioned, SSE-KMS, TLS only, 365-day expiry      |
| Monthly cost budget       | Account     | Alerts at 80% actual and 100% forecast spend      |
| Compute Optimizer         | Account     | Enrolled; optional                                |
| Alerts SNS topic          | Region      | Optional; own KMS key that CloudWatch can use     |
| Daily EBS snapshots       | Region      | Optional; volumes tagged `Backup = daily`, 7 kept |
| Patch compliance scan     | Region      | Optional; instances tagged `PatchScan = daily`    |

"Region" means the provider's Region only.
To cover more Regions with the other regional settings, call the module once per Region with a provider alias, or use organization-wide GuardDuty from a delegated administrator account.

GuardDuty runs in the provider's Region and in each Region listed in `guardduty_regions`, with no provider aliases.
A detector created without `features` gets most of GuardDuty's optional protection plans, such as S3 data events and EBS malware scanning, and each bills after its 30-day trial.
To run core analysis only (CloudTrail management events, VPC flow logs and DNS logs), turn the plans off with `guardduty_disabled_features`:

```hcl
  guardduty_regions = ["eu-central-1", "us-east-1"]
  guardduty_disabled_features = [
    "S3_DATA_EVENTS",
    "EKS_AUDIT_LOGS",
    "EBS_MALWARE_PROTECTION",
    "RDS_LOGIN_EVENTS",
    "LAMBDA_NETWORK_LOGS",
  ]
```

Removing a name from `guardduty_disabled_features` doesn't turn the plan back on; turn it on in GuardDuty.
The provider Region's detector keeps its address, `aws_guardduty_detector.this`, so upgrading from v1.2.0 or adding Regions doesn't move or recreate it.

The KMS key and bucket policies only let CloudTrail use them for this module's trail, scoped by `aws:SourceArn`.

The alerts topic is off by default.
Turn it on with `create_alerts_topic`, and use the `alerts_topic_arn` output as the action of CloudWatch alarms.
It has its own KMS key because CloudWatch can't publish to a topic encrypted with the AWS-managed `alias/aws/sns` key.
Email subscribers must confirm from the email AWS sends them.

Daily snapshots and the patch scan are off by default, and select their targets by tag.
Once they're on, a volume or instance opts in by carrying the tag, so host modules such as [`terraform-aws-agent-host`](https://github.com/kloudlabs-io/terraform-aws-agent-host) don't create account-wide policies themselves.
The patch scan only records missing patches in Patch Manager; instances install updates themselves, for example with `unattended-upgrades`.

## Usage

```hcl
module "baseline" {
  source = "github.com/kloudlabs-io/terraform-aws-account-baseline?ref=v1.3.0"

  name          = "example-dev"
  budget_limit  = 100
  budget_emails = ["aws-alerts@example.com"]

  create_alerts_topic = true
  alerts_emails       = ["aws-alerts@example.com"]
}
```

Pin `ref` to a release tag.
See [`examples/complete`](examples/complete) for a full configuration.

To adopt the module in a stack that already has these resources under another module name, add `moved` blocks so nothing is recreated.

## Known accepted findings

Trivy reports two LOW findings that this module accepts by design; see [`.trivyignore.yaml`](.trivyignore.yaml):

- `AWS-0089`: no S3 access logging on the CloudTrail bucket
- `AWS-0162`: CloudTrail isn't delivered to CloudWatch Logs

## Development

Hooks need Terraform, TFLint, terraform-docs, Trivy, gitleaks and Node.js installed locally; the other hooks install themselves.

Tests in `tests/` run against a mocked AWS provider, so they need no credentials.

```shell
pre-commit install
pre-commit run --all-files
terraform init && terraform test
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.5.0 |
| aws | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_budgets_budget.monthly](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/budgets_budget) | resource |
| [aws_cloudtrail.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudtrail) | resource |
| [aws_computeoptimizer_enrollment_status.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/computeoptimizer_enrollment_status) | resource |
| [aws_dlm_lifecycle_policy.daily](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dlm_lifecycle_policy) | resource |
| [aws_ebs_encryption_by_default.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ebs_encryption_by_default) | resource |
| [aws_ec2_instance_metadata_defaults.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_instance_metadata_defaults) | resource |
| [aws_guardduty_detector.other](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_detector) | resource |
| [aws_guardduty_detector.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_detector) | resource |
| [aws_guardduty_detector_feature.disabled](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_detector_feature) | resource |
| [aws_iam_role.dlm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.dlm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_kms_alias.alerts](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_alias.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.alerts](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_kms_key.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_s3_account_public_access_block.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_account_public_access_block) | resource |
| [aws_s3_bucket.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket_lifecycle_configuration.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_lifecycle_configuration) | resource |
| [aws_s3_bucket_policy.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy) | resource |
| [aws_s3_bucket_public_access_block.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_versioning.cloudtrail](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |
| [aws_sns_topic.alerts](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic) | resource |
| [aws_sns_topic_subscription.alerts_email](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription) | resource |
| [aws_ssm_association.patch_scan](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ssm_association) | resource |
| [aws_caller_identity.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.alerts_key](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.cloudtrail_bucket](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.cloudtrail_key](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.dlm_assume](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| budget\_emails | Email addresses that get the budget alerts. | `list(string)` | n/a | yes |
| budget\_limit | Monthly cost budget in USD. | `number` | n/a | yes |
| name | Account name. Names the trail, its KMS key alias, its bucket (`<name>-cloudtrail-<account ID>`) and the budget (`<name>-monthly`). | `string` | n/a | yes |
| alerts\_emails | Email addresses subscribed to the alerts topic. Each must confirm the subscription from the email AWS sends. | `list(string)` | `[]` | no |
| alerts\_topic\_name | Name of the alerts topic; its KMS key alias is `alias/<topic name>`. Defaults to `<name>-alerts`. | `string` | `null` | no |
| budget\_actual\_threshold | Alert when actual spend passes this percentage of the budget. | `number` | `80` | no |
| budget\_forecast\_threshold | Alert when forecast spend passes this percentage of the budget. | `number` | `100` | no |
| cloudtrail\_noncurrent\_retention\_days | Days to keep noncurrent versions of CloudTrail log files. | `number` | `30` | no |
| cloudtrail\_retention\_days | Days to keep CloudTrail log files before they expire. | `number` | `365` | no |
| create\_alerts\_topic | Create an SNS topic for the account's alerts, encrypted with its own KMS key that CloudWatch alarms can use. | `bool` | `false` | no |
| dlm\_role\_name | Name of the IAM role Data Lifecycle Manager uses. Defaults to `<name>-dlm`. | `string` | `null` | no |
| enable\_compute\_optimizer | Enroll the account in AWS Compute Optimizer. Turn off where the organization's management account enrolls member accounts instead. | `bool` | `true` | no |
| enable\_daily\_snapshots | Create a Data Lifecycle Manager policy that snapshots every volume tagged with `snapshot_target_tags` once a day. | `bool` | `false` | no |
| enable\_patch\_scan | Create a daily Patch Manager compliance scan (`AWS-RunPatchBaseline`, Operation = Scan) of instances tagged with `patch_scan_target_tag`. | `bool` | `false` | no |
| guardduty\_disabled\_features | GuardDuty protection plans to turn off in every detector the module manages, such as `S3_DATA_EVENTS` or `EBS_MALWARE_PROTECTION`. The default, `[]`, keeps GuardDuty's defaults, which turn most plans on. | `set(string)` | `[]` | no |
| guardduty\_regions | Regions to run a GuardDuty detector in. The provider's Region always gets one, listed or not. | `set(string)` | `[]` | no |
| imds\_hop\_limit | Default IMDSv2 response hop limit for new instances in the Region. 2 lets containers on an instance reach IMDS; 1 doesn't. | `number` | `2` | no |
| patch\_scan\_association\_name | Name of the State Manager association that runs the scan. | `string` | `"patch-scan-daily"` | no |
| patch\_scan\_schedule | Schedule of the patch scan, as a cron or rate expression in UTC. | `string` | `"cron(0 2 * * ? *)"` | no |
| patch\_scan\_target\_tag | Tag that opts an instance in to the patch scan. | ```object({ key = string value = string })``` | ```{ "key": "PatchScan", "value": "daily" }``` | no |
| snapshot\_retention\_count | Number of daily snapshots to keep per volume. | `number` | `7` | no |
| snapshot\_target\_tags | Tags that opt a volume in to the daily snapshots. | `map(string)` | ```{ "Backup": "daily" }``` | no |
| snapshot\_time | Time of day (UTC, HH:MM) the daily snapshots start. | `string` | `"03:00"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| alerts\_kms\_key\_arn | ARN of the KMS key that encrypts the alerts topic. Null unless `create_alerts_topic` is true. |
| alerts\_topic\_arn | ARN of the alerts topic, for alarm actions. Null unless `create_alerts_topic` is true. |
| budget\_name | Name of the monthly cost budget. |
| cloudtrail\_arn | ARN of the multi-Region trail. |
| cloudtrail\_bucket | Name of the bucket that holds the CloudTrail logs. |
| cloudtrail\_kms\_key\_arn | ARN of the KMS key that encrypts the CloudTrail logs. |
| guardduty\_detector\_id | ID of the GuardDuty detector in the provider's Region. |
| guardduty\_detector\_ids | IDs of the GuardDuty detectors, by Region, including the provider's Region. |
| patch\_scan\_target\_tag | Tag that opts an instance in to the patch scan. Null unless `enable_patch_scan` is true. |
| snapshot\_target\_tags | Tags that opt a volume in to the daily snapshots. Null unless `enable_daily_snapshots` is true. |
<!-- END_TF_DOCS -->

## License

[MIT](LICENSE)
