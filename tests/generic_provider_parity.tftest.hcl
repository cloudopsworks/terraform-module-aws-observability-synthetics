mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
    }
  }
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }
  mock_data "aws_s3_bucket" {
    defaults = {
      arn = "arn:aws:s3:::example-synthetics-artifacts"
    }
  }
  mock_data "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:us-east-1:123456789012:example-alerts"
    }
  }
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/example-synthetics"
    }
  }
}

mock_provider "local" {}
mock_provider "null" {}
mock_provider "random" {}

variables {
  org                    = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).org
  spoke_def              = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).spoke_def
  vpc                    = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).vpc
  artifacts_bucket       = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).artifacts_bucket
  artifact_output_prefix = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).artifact_output_prefix
  code_package_prefix    = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).code_package_prefix
  create_alarms          = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).create_alarms
  default_sns_topic_name = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).default_sns_topic_name
  canary_defaults        = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).canary_defaults
  request_scripts        = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).request_scripts
  groups                 = jsondecode(file("tests/fixtures/generic-consumers.tfvars.json")).groups
}

run "generic_consumers_plan" {
  command = plan

  assert {
    condition     = length(aws_synthetics_canary.this) == 5
    error_message = "Expected generic fixture to produce five canaries."
  }

  assert {
    condition     = length(aws_ssm_parameter.canary_config) == 3
    error_message = "Only standard canaries should receive SSM configuration parameters."
  }

  assert {
    condition     = alltrue([for parameter in aws_ssm_parameter.canary_config : parameter.type == "SecureString"])
    error_message = "Standard canary configuration parameters must be SecureString values."
  }

  assert {
    condition     = yamldecode(aws_ssm_parameter.canary_config["consumer-b-service-health"].value).requests[0].include_synthetics_user_agent == false
    error_message = "The SSM request configuration must preserve an explicit false user-agent setting."
  }

  assert {
    condition     = aws_ssm_parameter.canary_config["consumer-b-service-health"].name == "synth-service-health-observability-prod-production-001-usea1-config"
    error_message = "SSM configuration parameter names must follow the Synthetics canary naming convention."
  }

  assert {
    condition     = local.canary_config_parameter_arns["consumer-b-service-health"] == "arn:aws:ssm:us-east-1:123456789012:parameter/synth-service-health-observability-prod-production-001-usea1-config"
    error_message = "Canary configuration parameter ARNs must be available when the IAM policy is planned."
  }

  assert {
    condition     = aws_synthetics_canary.this["consumer-b-service-health"].run_config[0].environment_variables["CONFIG_SSM_PARAMETER_NAME"] == aws_ssm_parameter.canary_config["consumer-b-service-health"].name
    error_message = "Standard canaries must receive their SSM configuration parameter name at runtime."
  }

  assert {
    condition     = !contains(keys(aws_ssm_parameter.canary_config), "consumer-a-script-ref")
    error_message = "Custom canaries must not receive standard-handler SSM configuration parameters."
  }

  assert {
    condition     = aws_synthetics_canary.this["consumer-a-script-ref"].handler == "custom_handler.handler"
    error_message = "Reusable script handler should be inherited for Consumer A script-ref."
  }

  assert {
    condition     = aws_synthetics_canary.this["consumer-a-script-inline"].handler == "inline_handler.handler"
    error_message = "Per-canary handler should override default handler for Consumer A inline script."
  }

  assert {
    condition     = aws_synthetics_canary.this["consumer-b-service-health"].runtime_version == "syn-nodejs-puppeteer-19.0"
    error_message = "TRACEURL should retain the Node.js Synthetics runtime."
  }

  assert {
    condition     = aws_synthetics_canary.this["consumer-c-private-post"].artifact_s3_location == "s3://example-synthetics-artifacts/synthetics/artifacts"
    error_message = "Artifact output prefix should be appended to artifact_s3_location."
  }

  assert {
    condition     = aws_synthetics_canary.this["consumer-c-private-post"].s3_key == "synthetics/packages/consumer-c-private-post.zip"
    error_message = "Code package prefix should be applied to canary package keys."
  }

  # Build IDs and timestamp triggers are intentionally unknown until apply.
  # Packaging lifecycle and ZIP contents are covered by test_packaging.py.
  assert {
    condition     = toset(keys(terraform_data.archive_url_nodejs)) == toset(keys(aws_s3_object.script_url_nodejs))
    error_message = "Every Node.js standard upload must have an apply-time ZIP builder."
  }

  assert {
    condition     = toset(keys(terraform_data.archive_url_python)) == toset(keys(aws_s3_object.script_url_python))
    error_message = "Every Python standard upload must have an apply-time ZIP builder."
  }

  assert {
    condition     = toset(concat(keys(terraform_data.script_custom_node), keys(terraform_data.script_custom_python))) == toset(keys(aws_s3_object.script_custom))
    error_message = "Every custom script upload must have an apply-time ZIP builder."
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.canary_failed["consumer-a-script-inline"].alarm_actions) == 2
    error_message = "Consumer A script-inline should include its own SNS topic ARN plus the default topic."
  }

  assert {
    condition     = length(aws_cloudwatch_metric_alarm.canary_failed["consumer-b-service-health"].alarm_actions) == 1
    error_message = "Consumer B alarm should not inherit Consumer A notification topics."
  }
}

run "group_secret_access_plan" {
  command = plan

  variables {
    groups = [
      {
        name     = "with-secrets"
        canaries = []
        secrets = [
          { arn = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/default-abc123" },
          {
            arn         = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/east-abc123"
            kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/12345678-0000-0000-0000-000000000001"
          },
          {
            arn         = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/east-shared-abc123"
            kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/12345678-0000-0000-0000-000000000001"
          },
          {
            arn         = "arn:aws:secretsmanager:us-west-2:123456789012:secret:canary/west-abc123"
            kms_key_arn = "arn:aws:kms:us-west-2:123456789012:key/12345678-0000-0000-0000-000000000002"
          },
        ]
      },
      { name = "empty-secrets", canaries = [], secrets = [] },
      { name = "omitted-secrets", canaries = [] },
    ]
  }

  assert {
    condition     = length(data.aws_secretsmanager_secret.canary) == 0 && length(data.aws_kms_key.canary) == 0
    error_message = "Explicit ARN selectors must not perform metadata lookups."
  }

  assert {
    condition = toset(flatten([
      for statement in data.aws_iam_policy_document.synthetic_policy["with-secrets"].statement : statement.resources
      if contains(statement.actions, "secretsmanager:GetSecretValue") && statement.effect == "Allow"
    ])) == toset([for secret in var.groups[0].secrets : secret.arn])
    error_message = "GetSecretValue must allow exactly the declared secret ARNs."
  }

  assert {
    condition = toset(flatten([
      for statement in data.aws_iam_policy_document.synthetic_policy["with-secrets"].statement : statement.actions
      if anytrue([for action in statement.actions : startswith(action, "secretsmanager:")])
    ])) == toset(["secretsmanager:GetSecretValue"])
    error_message = "GetSecretValue must be the only Secrets Manager action granted."
  }

  assert {
    condition = length([
      for statement in data.aws_iam_policy_document.synthetic_policy["with-secrets"].statement : statement
      if contains(statement.actions, "kms:Decrypt")
      ]) == 2 && alltrue([
      for key_arn in toset([for secret in var.groups[0].secrets : secret.kms_key_arn if can(secret.kms_key_arn)]) : length([
        for statement in data.aws_iam_policy_document.synthetic_policy["with-secrets"].statement : statement
        if statement.effect == "Allow" &&
        toset(statement.actions) == toset(["kms:Decrypt"]) &&
        toset(statement.resources) == toset([key_arn]) &&
        length(statement.condition) == 2 &&
        anytrue([
          for condition in statement.condition : condition.test == "StringEquals" &&
          condition.variable == "kms:ViaService" &&
          toset(condition.values) == toset(["secretsmanager.${split(":", key_arn)[3]}.amazonaws.com"])
        ]) &&
        anytrue([
          for condition in statement.condition : condition.test == "StringEquals" &&
          condition.variable == "kms:EncryptionContext:SecretARN" &&
          toset(condition.values) == toset([
            for secret in var.groups[0].secrets : secret.arn if try(secret.kms_key_arn == key_arn, false)
          ])
        ])
      ]) == 1
    ])
    error_message = "Decrypt on each key must be allowed only for that key's secret ARNs and regional Secrets Manager service."
  }

  assert {
    condition = alltrue([
      for group in ["empty-secrets", "omitted-secrets"] : alltrue(flatten([
        for statement in data.aws_iam_policy_document.synthetic_policy[group].statement : [
          for action in statement.actions : !startswith(action, "secretsmanager:") && !startswith(action, "kms:")
        ]
      ]))
    ])
    error_message = "Empty or omitted secret lists must grant neither Secrets Manager access nor decryption permissions."
  }
}

run "resolve_secret_and_key_selectors" {
  command = plan

  variables {
    groups = [{
      name     = "resolve"
      canaries = []
      secrets = [
        { name = "canary/login", kms_key_id = "12345678-0000-4000-8000-000000000001" },
        { id = "canary/login", kms_key_name = "canary/login" },
        { name = "canary/login", kms_key_name = "alias/canary/login" },
      ]
    }]
  }

  override_data {
    target = data.aws_secretsmanager_secret.canary
    values = { arn = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/login-abc123" }
  }

  override_data {
    target = data.aws_kms_key.canary
    values = { arn = "arn:aws:kms:us-east-1:123456789012:key/12345678-0000-4000-8000-000000000001" }
  }

  assert {
    condition = (
      length(data.aws_secretsmanager_secret.canary) == 3 &&
      alltrue([for lookup in data.aws_secretsmanager_secret.canary : lookup.name == "canary/login"])
    )
    error_message = "Secret lookups must accept both names and bare IDs."
  }

  assert {
    condition = (
      data.aws_kms_key.canary["resolve/0"].key_id == var.groups[0].secrets[0].kms_key_id &&
      data.aws_kms_key.canary["resolve/1"].key_id == "alias/canary/login" &&
      data.aws_kms_key.canary["resolve/2"].key_id == "alias/canary/login"
    )
    error_message = "KMS lookups must accept IDs and normalize aliases to exactly one alias/ prefix."
  }

  assert {
    condition = toset(flatten([
      for statement in data.aws_iam_policy_document.synthetic_policy["resolve"].statement : statement.resources
      if contains(statement.actions, "secretsmanager:GetSecretValue")
    ])) == toset([for secret in data.aws_secretsmanager_secret.canary : secret.arn])
    error_message = "GetSecretValue must use only the full ARNs returned by the metadata lookups."
  }

  assert {
    condition = alltrue([
      for index, key in data.aws_kms_key.canary : length([
        for statement in data.aws_iam_policy_document.synthetic_policy["resolve"].statement : statement
        if contains(statement.actions, "kms:Decrypt") && toset(statement.resources) == toset([key.arn]) && anytrue([
          for condition in statement.condition : condition.variable == "kms:EncryptionContext:SecretARN" &&
          toset(condition.values) == toset([data.aws_secretsmanager_secret.canary[index].arn])
        ])
      ]) == 1
    ])
    error_message = "Each KMS lookup must grant Decrypt on the resolved key ARN with the resolved secret ARN as context."
  }
}

run "resolve_service_managed_secrets" {
  command = plan

  variables {
    groups = [{
      name     = "managed"
      canaries = []
      secrets = [
        { name = "cognito-idp!exampleclientid" },
        { id = "cognito-idp!exampleclientid" },
        { arn = "arn:aws:secretsmanager:us-east-1:123456789012:secret:rds!db-example-abc123" },
      ]
    }]
  }

  override_data {
    target = data.aws_secretsmanager_secret.canary
    values = { arn = "arn:aws:secretsmanager:us-east-1:123456789012:secret:cognito-idp!exampleclientid-def456" }
  }

  assert {
    condition = (
      data.aws_secretsmanager_secret.canary["managed/0"].name == "cognito-idp!exampleclientid" &&
      data.aws_secretsmanager_secret.canary["managed/1"].name == "cognito-idp!exampleclientid" &&
      toset(flatten([
        for statement in data.aws_iam_policy_document.synthetic_policy["managed"].statement : statement.resources
        if contains(statement.actions, "secretsmanager:GetSecretValue")
      ])) == toset([var.groups[0].secrets[2].arn, "arn:aws:secretsmanager:us-east-1:123456789012:secret:cognito-idp!exampleclientid-def456"])
    )
    error_message = "Service-managed secret lookups and IAM grants must preserve the service prefix and exclamation mark."
  }
}

run "resolve_regional_arn_ids" {
  command = plan

  variables {
    groups = [{
      name     = "regional"
      canaries = []
      secrets = [{
        id         = "arn:aws:secretsmanager:us-west-2:123456789012:secret:rds!db-remote-abc123"
        kms_key_id = "arn:aws:kms:us-west-2:123456789012:alias/canary/remote"
      }]
    }]
  }

  override_data {
    target = data.aws_kms_key.canary
    values = { arn = "arn:aws:kms:us-west-2:123456789012:key/12345678-0000-0000-0000-000000000004" }
  }

  assert {
    condition = (
      data.aws_secretsmanager_secret.canary["regional/0"].arn == var.groups[0].secrets[0].id &&
      data.aws_secretsmanager_secret.canary["regional/0"].region == "us-west-2" &&
      data.aws_kms_key.canary["regional/0"].key_id == var.groups[0].secrets[0].kms_key_id &&
      data.aws_kms_key.canary["regional/0"].region == "us-west-2"
    )
    error_message = "Secret IDs and KMS alias IDs supplied as ARNs must be looked up in the Region encoded by the ARN."
  }
}

run "resolve_multiregion_key_id" {
  command = plan

  variables {
    groups = [{
      name     = "replica"
      canaries = []
      secrets = [{
        arn        = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/replica-abc123"
        kms_key_id = "mrk-1234567890abcdef1234567890abcdef"
      }]
    }]
  }

  override_data {
    target = data.aws_kms_key.canary
    values = { arn = "arn:aws:kms:us-east-1:123456789012:key/mrk-1234567890abcdef1234567890abcdef" }
  }

  assert {
    condition = anytrue([
      for statement in data.aws_iam_policy_document.synthetic_policy["replica"].statement :
      contains(statement.actions, "kms:Decrypt") && contains(statement.resources, data.aws_kms_key.canary["replica/0"].arn)
    ])
    error_message = "A bare multi-Region key ID must grant decryption on the resolved regional key ARN."
  }
}

run "reject_conflicting_secret_selectors" {
  command = plan

  variables {
    groups = [{
      name     = "conflicting-secret"
      canaries = []
      secrets = [{
        arn  = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/login-abc123"
        name = "canary/login"
      }]
    }]
  }

  expect_failures = [var.groups]
}

run "reject_conflicting_kms_selectors" {
  command = plan

  variables {
    groups = [{
      name     = "conflicting-key"
      canaries = []
      secrets = [{
        arn          = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/login-abc123"
        kms_key_id   = "12345678-0000-4000-8000-000000000001"
        kms_key_name = "canary/login"
      }]
    }]
  }

  expect_failures = [var.groups]
}

run "reject_wildcard_secret_arn" {
  command = plan

  variables {
    groups = [{
      name     = "bad-secret-arn"
      canaries = []
      secrets  = [{ arn = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/*" }]
    }]
  }

  expect_failures = [var.groups]
}

run "reject_wildcard_kms_key_arn" {
  command = plan

  variables {
    groups = [{
      name     = "bad-key-arn"
      canaries = []
      secrets = [{
        arn         = "arn:aws:secretsmanager:us-east-1:123456789012:secret:canary/login-abc123"
        kms_key_arn = "arn:aws:kms:us-east-1:123456789012:key/*"
      }]
    }]
  }

  expect_failures = [var.groups]
}
