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
