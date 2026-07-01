# Unit Tests for tf-atom-organizations-account-aws
#
# These tests use a mock provider — no real AWS calls are made.
# Run with:         terraform test -test-directory=tests/unit
# Run verbose:      terraform test -test-directory=tests/unit -verbose
# Run specific:     terraform test -test-directory=tests/unit -run "creates_when_enabled"
#
# IMPORTANT: assertions target values that are KNOWN at plan time under a mock
# provider (the tf-label id string, resource-count length, input pass-throughs).
# Computed attributes such as the account's arn/id are UNKNOWN under a mock
# provider and must not be asserted on directly.

mock_provider "aws" {}

# Required labels + module inputs shared by all runs.
variables {
  namespace = "eg"
  stage     = "test"
  name      = "thing"

  email = "aws+eg-test-thing@example.com"
}

# ---------------------------------------------------------------------------
# Test: module creates the account when enabled (default)
# ---------------------------------------------------------------------------
run "creates_when_enabled" {
  command = plan

  # Exactly one account resource is planned when enabled.
  assert {
    condition     = length(aws_organizations_account.this) == 1
    error_message = "Expected exactly one aws_organizations_account when enabled."
  }

  # The account name is the tf-label id, which is plan-known: "eg-test-thing".
  assert {
    condition     = aws_organizations_account.this[0].name == "eg-test-thing"
    error_message = "Account name must equal the tf-label id 'eg-test-thing'."
  }

  # The email input passes through to the resource unchanged.
  assert {
    condition     = aws_organizations_account.this[0].email == "aws+eg-test-thing@example.com"
    error_message = "Account email must match the provided email input."
  }
}

# ---------------------------------------------------------------------------
# Test: non-default inputs pass through to the resource
# ---------------------------------------------------------------------------
run "passes_through_inputs" {
  command = plan

  variables {
    parent_id                  = "ou-abcd-12345678"
    iam_user_access_to_billing = "ALLOW"
    role_name                  = "MyOrgAccessRole"
  }

  assert {
    condition     = aws_organizations_account.this[0].parent_id == "ou-abcd-12345678"
    error_message = "parent_id must pass through to the account resource."
  }

  assert {
    condition     = aws_organizations_account.this[0].iam_user_access_to_billing == "ALLOW"
    error_message = "iam_user_access_to_billing must pass through to the account resource."
  }

  assert {
    condition     = aws_organizations_account.this[0].role_name == "MyOrgAccessRole"
    error_message = "role_name must pass through to the account resource."
  }
}

# ---------------------------------------------------------------------------
# Test: module creates nothing when disabled
# ---------------------------------------------------------------------------
run "disabled_creates_nothing" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = length(aws_organizations_account.this) == 0
    error_message = "No account resource must be planned when enabled = false."
  }

  assert {
    condition     = output.arn == null
    error_message = "arn output must be null when the module is disabled."
  }

  assert {
    condition     = output.id == null
    error_message = "id output must be null when the module is disabled."
  }
}
