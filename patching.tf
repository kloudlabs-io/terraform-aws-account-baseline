# Optional daily patch compliance scan (no installs) of managed instances
# tagged with var.patch_scan_target_tag (PatchScan = daily by default).
# Instances install their own updates, for example with unattended-upgrades;
# the scan records what's missing, per instance, in Patch Manager.
resource "aws_ssm_association" "patch_scan" {
  count = var.enable_patch_scan ? 1 : 0

  name             = "AWS-RunPatchBaseline"
  association_name = var.patch_scan_association_name

  schedule_expression = var.patch_scan_schedule

  parameters = {
    Operation = "Scan"
  }

  targets {
    key    = "tag:${var.patch_scan_target_tag.key}"
    values = [var.patch_scan_target_tag.value]
  }
}
