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
}
