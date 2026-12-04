# GuardDuty detectors: one in the provider's Region, plus one in each other
# Region in `guardduty_regions`, through the provider's per-resource `region`
# argument. The provider Region's detector keeps its own resource address, so
# adding Regions never moves or recreates it.
#
# A detector created without `features` gets every optional protection plan
# that GuardDuty enables by default. `guardduty_disabled_features` turns
# plans off in every detector the module manages.

locals {
  guardduty_provider_region = data.aws_region.this.region
  guardduty_other_regions   = setsubtract(var.guardduty_regions, [local.guardduty_provider_region])

  guardduty_detector_ids = merge(
    { (local.guardduty_provider_region) = aws_guardduty_detector.this.id },
    { for region, detector in aws_guardduty_detector.other : region => detector.id },
  )

  guardduty_disabled_features = {
    for pair in setproduct(setunion([local.guardduty_provider_region], local.guardduty_other_regions), var.guardduty_disabled_features) :
    "${pair[0]}/${pair[1]}" => { region = pair[0], name = pair[1] }
  }
}

resource "aws_guardduty_detector" "this" {
  enable = true
}

resource "aws_guardduty_detector" "other" {
  for_each = local.guardduty_other_regions

  region = each.key
  enable = true
}

# Removing a name from `guardduty_disabled_features` only drops the resource
# from state; GuardDuty keeps the plan off until it's turned on again.
resource "aws_guardduty_detector_feature" "disabled" {
  for_each = local.guardduty_disabled_features

  region      = each.value.region
  detector_id = local.guardduty_detector_ids[each.value.region]
  name        = each.value.name
  status      = "DISABLED"
}
