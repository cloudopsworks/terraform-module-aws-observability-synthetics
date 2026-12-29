##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

# groups: # (Optional) Canary groups and their execution settings. Defaults to [].
#   - name: "" # (Required) Unique canary group name.
#     tags: {} # (Optional) Additional group tags. Defaults to {}.
#     secrets: # (Optional) Secrets Manager grants for the shared group role. Defaults to [].
#       - arn: null # (Optional) Full secret ARN including its generated suffix. Defaults to null. Set exactly one of arn, id, or name.
#         id: null # (Optional) Exact secret name or full ARN for metadata lookup. Defaults to null.
#         name: null # (Optional) Exact secret name for lookup, for example cognito-idp!exampleclientid. Defaults to null.
#         kms_key_arn: null # (Optional) Full KMS key ARN. Set at most one KMS selector. Defaults to null.
#         kms_key_id: null # (Optional) Key ID, key ARN, alias, or alias ARN for lookup. Defaults to null.
#         kms_key_name: null # (Optional) KMS alias name, normalized to the alias/ prefix for lookup. Defaults to null.
#     vpc: # (Optional) Group networking overrides. Defaults to the module VPC settings.
#       enabled: true # (Optional) Enable VPC for this group when module VPC networking is enabled. Defaults to true.
#       ipv6_allowed_for_dual_stack: null # (Optional) Allow dual-stack IPv6. Defaults to canary_defaults.vpc, then vpc.
#     default_artifact_config: # (Optional) Group run artifact encryption. Defaults to canary_defaults.artifact_config.
#       s3_encryption: # (Optional) Group S3 encryption settings.
#         encryption_mode: null # (Optional) SSE_S3 or SSE_KMS. Defaults to null.
#         kms_key_arn: null # (Optional) KMS key ARN for SSE_KMS. Defaults to null.
#     default_run_config: # (Optional) Group canary runtime settings. Defaults to runtime defaults.
#       environment_variables: {} # (Optional) Environment variables. Defaults to {}.
#       timeout: null # (Optional) Runtime timeout in seconds. Defaults to the provider configuration.
#       memory_mb: null # (Optional) Runtime memory in MB. Defaults to the provider configuration.
#       tracing: null # (Optional) Enable X-Ray tracing. Defaults to the provider configuration.
#       ephemeral_storage_mb: null # (Optional) Ephemeral storage in MB, minimum 1024. Defaults to canary_defaults.run_config.
#     default_schedule_retry: # (Optional) Group schedule retry policy. Defaults to canary_defaults.schedule_retry.
#       max_retries: null # (Optional) Maximum scheduling retries, minimum 0. Defaults to canary_defaults.schedule_retry.
#     validation_mode: null # (Optional) legacy or strict. Defaults to canary_defaults.validation_mode or the request type default.
#     canaries: # (Required) Canaries in the group. Use [] for an empty group.
#       - name: "" # (Required) Unique canary name within the group. Use lowercase alphanumeric characters or hyphens.
#         description: "" # (Optional) Canary description included in its alarm. Defaults to the module alarm description if omitted.
#         enabled: true # (Optional) Start the canary. Defaults to true.
#         tags: {} # (Optional) Additional canary tags. Defaults to {}.
#         preserve_lambda: false # (Optional) Preserve Lambda after deleting the canary. Defaults to false.
#
##         Runtime and handler defaults depend on the resolved request type.
#         Use syn-python-selenium-14.0 with canary_handler.handler for URL.
#         Use syn-nodejs-puppeteer-19.0 for API, JSURL, TRACEURL, and SCRIPT.
#         For that Node.js runtime the handlers are canary_handler.handler for API and
#         JSURL, trace_canary_handler.handler for TRACEURL, and custom_handler.handler for SCRIPT.
#
#         runtime_version: "" # (Optional) AWS Synthetics runtime version. Defaults to the referenced script or request type.
#         handler: "" # (Optional) Handler override. Defaults to the referenced script or request type.
#         validation_mode: null # (Optional) legacy or strict. Defaults to group, module, or request type settings.
#         vpc: # (Optional) Canary networking overrides. Defaults to group or module VPC settings.
#           ipv6_allowed_for_dual_stack: null # (Optional) Allow dual-stack IPv6. Defaults to group, canary_defaults.vpc, or vpc.
#         artifact_config: # (Optional) Canary run artifact encryption. Defaults to group or module settings.
#           s3_encryption: # (Optional) Canary S3 encryption settings.
#             encryption_mode: null # (Optional) SSE_S3 or SSE_KMS. Defaults to null.
#             kms_key_arn: null # (Optional) KMS key ARN for SSE_KMS. Defaults to null.
#         schedule_expression: "rate(5 minutes)" # (Optional) CloudWatch rate or cron expression. Defaults to "rate(5 minutes)".
#         schedule_duration: null # (Optional) Schedule duration in seconds. Defaults to the provider configuration.
#         schedule_retry: # (Optional) Canary schedule retry policy. Defaults to group or module settings.
#           max_retries: null # (Optional) Maximum scheduling retries, minimum 0. Defaults to group or module settings.
#         success_retention_period: 1 # (Optional) Days to retain successful runs. Defaults to 1.
#         failure_retention_period: 1 # (Optional) Days to retain failed runs. Defaults to 1.
#         requests_type: "URL" # (Optional) URL, SCRIPT, API, JSURL, TRACEURL, HTTP, HTTP_API, BROWSER_URL, or BROWSER_SCRIPT. Defaults to URL.
#         request_script: "" # (Optional) Inline script source. Defaults to empty. Provide it or request_script_ref for SCRIPT and BROWSER_SCRIPT.
#         request_script_ref: "" # (Optional) Reusable script name from request_scripts. Defaults to unset. Its content and runtime take precedence when set.
#         requests: # (Required) List of requests for standard canaries.
#           - url: "" # (Required) HTTP or HTTPS endpoint for a standard request.
#             timeout: 30 # (Optional) Request timeout in seconds. Defaults to 30.
#             method: "GET" # (Optional) GET, POST, PUT, or DELETE. Defaults to GET.
#             headers: {} # (Optional) Request headers. Defaults to {}.
#             include_synthetics_user_agent: false # (Optional) Add the Synthetics identifier to User-Agent. Defaults to false.
#             body: "" # (Optional) HTTP body. Defaults to empty. Required for POST and PUT in strict mode.
#             assertions: # (Optional) Request assertions. Defaults to [].
#               - type: "STATUS_CODE" # (Required) STATUS_CODE or RESPONSE_TIME.
#                 operator: "EQUALS" # (Required) EQUALS, NOT_EQUALS, GREATER_THAN, or LESS_THAN.
#                 value: 200 # (Required) Expected status code or response time in seconds.
#             retry: # (Optional) Request retry policy. Defaults to 3 attempts, 5 seconds apart.
#               count: 3 # (Optional) Number of attempts, including the first. Defaults to 3.
#               interval: 5 # (Optional) Seconds between attempts. Defaults to 5.
#         run_config: # (Optional) Canary runtime settings. Defaults to group or runtime settings.
#           environment_variables: {} # (Optional) Environment variables merged over the group map. Defaults to {}.
#           timeout: null # (Optional) Runtime timeout in seconds. Defaults to the group or provider configuration.
#           memory_mb: null # (Optional) Runtime memory in MB. Defaults to the group or provider configuration.
#           tracing: null # (Optional) Enable X-Ray tracing. Defaults to the group or provider configuration.
#           ephemeral_storage_mb: null # (Optional) Ephemeral storage in MB, minimum 1024. Defaults to group or module settings.
#         alarms: # (Optional) CloudWatch alarms for this canary. Defaults to the module alarm settings.
#           enabled: true # (Optional) Create alarms when create_alarms is true. Defaults to true.
#           priority: 4 # (Optional) Alarm priority in tags and names, typically 1 through 5. Defaults to 4.
#           description: "" # (Optional) Compatibility field. Defaults to empty. The alarm uses the canary description or alarms_defaults.description.
#           evaluation_periods: "1" # (Optional) Evaluation periods. Defaults to alarms_defaults.evaluation_periods.
#           period: "900" # (Optional) Evaluation period in seconds. Defaults to alarms_defaults.period.
#           threshold: "90" # (Optional) Alarm threshold. Defaults to alarms_defaults.threshold.
#           metric: "SuccessPercent" # (Optional) SuccessPercent, Failure, or Duration. Defaults to alarms_defaults.metric.
#           condition: "LessThanThreshold" # (Optional) GreaterThanOrEqualToThreshold, GreaterThanThreshold, LessThanThreshold, or LessThanOrEqualToThreshold. Defaults to alarms_defaults.condition.
#           statistic: "Average" # (Optional) SampleCount, Average, Sum, Minimum, or Maximum. Defaults to Sum for Failure and Average otherwise.
#           notifications: # (Optional) Extra SNS notifications in addition to the default topic. Defaults to [].
#             - sns_topic_name: "" # (Optional) SNS topic name for lookup. Defaults to "".
#             - sns_topic_arn: "" # (Optional) SNS topic ARN. Defaults to "".
variable "groups" {
  description = "(Optional) Canary group settings. Defaults to an empty list. Canary ZIP archives are rebuilt and uploaded on every apply."
  type        = any
  default     = []

  validation {
    condition = alltrue([
      for group in var.groups : try(group.secrets, null) == null || try(alltrue([
        for secret in concat([], group.secrets) :
        length(compact([try(secret.arn, null), try(secret.id, null), try(secret.name, null)])) == 1 &&
        length(compact([try(secret.kms_key_arn, null), try(secret.kms_key_id, null), try(secret.kms_key_name, null)])) <= 1 &&
        alltrue([
          for field, value in secret : value == null || can(regex({
            arn          = "^arn:aws[a-z0-9-]*:secretsmanager:[a-z0-9-]+:[0-9]{12}:secret:([a-z0-9-]+!)?[A-Za-z0-9/_+=.@-]+-[A-Za-z0-9]{6}$"
            id           = "^(([a-z0-9-]+!)?[A-Za-z0-9/_+=.@-]+|arn:aws[a-z0-9-]*:secretsmanager:[a-z0-9-]+:[0-9]{12}:secret:([a-z0-9-]+!)?[A-Za-z0-9/_+=.@-]+-[A-Za-z0-9]{6})$"
            name         = "^([a-z0-9-]+!)?[A-Za-z0-9/_+=.@-]+$"
            kms_key_arn  = "^arn:aws[a-z0-9-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[A-Za-z0-9-]+$"
            kms_key_id   = "^([A-Za-z0-9-]+|alias/[A-Za-z0-9/_-]+|arn:aws[a-z0-9-]*:kms:[a-z0-9-]+:[0-9]{12}:(key|alias)/[A-Za-z0-9/_-]+)$"
            kms_key_name = "^[A-Za-z0-9/_-]+$"
          }[field], value))
        ])
      ]), false)
    ])
    error_message = "Each group secrets entry must set exactly one of arn, id, or name and at most one of kms_key_arn, kms_key_id, or kms_key_name. Use exact names, IDs, or full ARNs without wildcards."
  }

  validation {
    condition = alltrue(flatten([
      for group in var.groups : [
        for canary in try(group.canaries, []) : contains(
          ["URL", "SCRIPT", "API", "JSURL", "TRACEURL", "HTTP", "HTTP_API", "BROWSER_URL", "BROWSER_SCRIPT"],
          upper(coalesce(try(canary.requests_type, null), "URL"))
        )
      ]
    ]))
    error_message = "Each canary requests_type must be one of URL, SCRIPT, API, JSURL, TRACEURL, HTTP, HTTP_API, BROWSER_URL, or BROWSER_SCRIPT."
  }

  validation {
    condition = alltrue(flatten([
      for group in var.groups : concat(
        [
          contains(["legacy", "strict"], lower(coalesce(try(group.validation_mode, null), "legacy")))
        ],
        [
          for canary in try(group.canaries, []) : contains(["legacy", "strict"], lower(coalesce(try(canary.validation_mode, null), "legacy")))
        ]
      )
    ]))
    error_message = "validation_mode must be legacy or strict when set at group or canary level."
  }

  validation {
    condition = alltrue(flatten([
      for group in var.groups : concat(
        [
          coalesce(try(group.default_schedule_retry.max_retries, null), 0) >= 0
        ],
        [
          for canary in try(group.canaries, []) : coalesce(try(canary.schedule_retry.max_retries, null), 0) >= 0
        ]
      )
    ]))
    error_message = "schedule_retry.max_retries must be greater than or equal to 0 when set."
  }

  validation {
    condition = alltrue(flatten([
      for group in var.groups : concat(
        [
          coalesce(try(group.default_run_config.ephemeral_storage_mb, null), 1024) >= 1024
        ],
        [
          for canary in try(group.canaries, []) : coalesce(try(canary.run_config.ephemeral_storage_mb, null), 1024) >= 1024
        ]
      )
    ]))
    error_message = "run_config.ephemeral_storage_mb must be at least 1024 MB when set."
  }

  validation {
    condition = alltrue(flatten([
      for group in var.groups : concat(
        [
          try(contains(["SSE_S3", "SSE_KMS"], upper(group.default_artifact_config.s3_encryption.encryption_mode)), true)
        ],
        [
          for canary in try(group.canaries, []) : try(contains(["SSE_S3", "SSE_KMS"], upper(canary.artifact_config.s3_encryption.encryption_mode)), true)
        ]
      )
    ]))
    error_message = "artifact_config.s3_encryption.encryption_mode must be SSE_S3 or SSE_KMS when set."
  }
}

# default_sns_topic_name: "" # (Optional) Default SNS topic name for alarm notifications. Defaults to "".
variable "default_sns_topic_name" {
  description = "(Optional) Default SNS topic name for notifications. Defaults to an empty string."
  type        = string
  default     = ""
  nullable    = false
}

# create_alarms: true # (Optional) Enable CloudWatch alarms for canaries. Defaults to true.
variable "create_alarms" {
  description = "(Optional) Create CloudWatch alarms for canaries. Defaults to true."
  type        = bool
  default     = true
}

# alarms_defaults: # (Optional) Module-wide alarm defaults. Defaults to {} with the settings below.
#   enabled: true # (Optional) Compatibility field. Defaults to true. Use create_alarms to control module-wide alarm creation.
#   evaluation_periods: "1" # (Optional) Minimum number of periods for evaluation. Defaults to "1".
#   period: "900" # (Optional) Evaluation period in seconds. Defaults to "900".
#   threshold: "90" # (Optional) Alarm threshold. Defaults to "90".
#   metric: "SuccessPercent" # (Optional) SuccessPercent, Failure, or Duration. Defaults to SuccessPercent.
#   condition: "LessThanThreshold" # (Optional) GreaterThanOrEqualToThreshold, GreaterThanThreshold, LessThanThreshold, or LessThanOrEqualToThreshold. Defaults to LessThanThreshold.
#   description: "This alarm is triggered when the canary fails." # (Optional) Default alarm description. Defaults to the example shown.
variable "alarms_defaults" {
  description = "(Optional) Default CloudWatch alarm settings. Defaults to an empty object with optional attribute defaults."
  type = object({
    enabled            = optional(bool, true)
    evaluation_periods = optional(string, "1")
    period             = optional(string, "900")
    threshold          = optional(string, "90")
    metric             = optional(string, "SuccessPercent")
    condition          = optional(string, "LessThanThreshold")
    description        = optional(string, "This alarm is triggered when the canary fails.")
  })
  default = {}
}

# request_scripts: # (Optional) Reusable scripts referenced by request_script_ref. Defaults to [].
#   - name: "" # (Required) Unique script reference name.
#     content: | # (Required) Python or Node.js script source.
#     runtime_version: "" # (Required) AWS Synthetics runtime version, for example syn-nodejs-puppeteer-19.0.
#     handler: "custom_handler.handler" # (Optional) Handler function name. Defaults to custom_handler.handler.
variable "request_scripts" {
  description = "(Optional) Reusable canary scripts. Defaults to an empty list."
  type = list(object({
    name            = string
    content         = string
    runtime_version = string
    handler         = optional(string, "custom_handler.handler")
  }))
  default = []
}

# vpc: # (Required) VPC configuration for canary execution.
#   enabled: true # (Optional) Enable VPC networking. Defaults to true.
#   vpc_id: "" # (Optional) VPC ID. Defaults to "" and is required when using a VPC.
#   subnet_ids: [] # (Optional) Canary subnet IDs. Defaults to [] and is required when using a VPC.
#   security_group_ids: [] # (Optional) Additional security group IDs. Defaults to [].
#   ipv6_allowed_for_dual_stack: null # (Optional) Allow dual-stack IPv6. Defaults to null (provider default).
variable "vpc" {
  description = "(Required) VPC configuration for canary execution."
  type = object({
    enabled                     = optional(bool, true)
    vpc_id                      = optional(string, "")
    subnet_ids                  = optional(list(string), [])
    security_group_ids          = optional(list(string), [])
    ipv6_allowed_for_dual_stack = optional(bool)
  })
}

# canary_defaults: # (Optional) Module-wide canary defaults. Defaults to {}.
#   validation_mode: null # (Optional) legacy or strict. Defaults to strict for request aliases and legacy otherwise.
#   artifact_config: # (Optional) Default run artifact encryption. Defaults to {}.
#     s3_encryption: # (Optional) S3 encryption settings. Defaults to the provider configuration.
#       encryption_mode: null # (Optional) SSE_S3 or SSE_KMS. Defaults to the provider configuration.
#       kms_key_arn: null # (Optional) KMS key ARN for SSE_KMS. Defaults to null.
#   run_config: # (Optional) Default canary runtime settings. Defaults to {}.
#     ephemeral_storage_mb: null # (Optional) Ephemeral storage in MB, minimum 1024. Defaults to the provider configuration.
#   schedule_retry: # (Optional) Default schedule retry policy. Defaults to {}.
#     max_retries: null # (Optional) Maximum scheduling retries, minimum 0. Defaults to the provider configuration.
#   vpc: # (Optional) Default canary networking overrides. Defaults to {}.
#     ipv6_allowed_for_dual_stack: null # (Optional) Allow dual-stack IPv6. Defaults to the vpc setting.
variable "canary_defaults" {
  description = "(Optional) Module-wide canary runtime and validation settings. Defaults to an empty object."
  type = object({
    validation_mode = optional(string)
    artifact_config = optional(object({
      s3_encryption = optional(object({
        encryption_mode = optional(string)
        kms_key_arn     = optional(string)
      }))
    }), {})
    run_config = optional(object({
      ephemeral_storage_mb = optional(number)
    }), {})
    schedule_retry = optional(object({
      max_retries = optional(number)
    }), {})
    vpc = optional(object({
      ipv6_allowed_for_dual_stack = optional(bool)
    }), {})
  })
  default = {}

  validation {
    condition     = contains(["legacy", "strict"], lower(coalesce(try(var.canary_defaults.validation_mode, null), "legacy")))
    error_message = "canary_defaults.validation_mode must be either legacy or strict when set."
  }

  validation {
    condition     = try(contains(["SSE_S3", "SSE_KMS"], upper(var.canary_defaults.artifact_config.s3_encryption.encryption_mode)), true)
    error_message = "canary_defaults.artifact_config.s3_encryption.encryption_mode must be SSE_S3 or SSE_KMS when set."
  }

  validation {
    condition     = coalesce(try(var.canary_defaults.schedule_retry.max_retries, null), 0) >= 0
    error_message = "canary_defaults.schedule_retry.max_retries must be greater than or equal to 0 when set."
  }

  validation {
    condition     = coalesce(try(var.canary_defaults.run_config.ephemeral_storage_mb, null), 1024) >= 1024
    error_message = "canary_defaults.run_config.ephemeral_storage_mb must be at least 1024 MB when set."
  }
}

# artifact_output_prefix: "" # (Optional) Prefix for canary run artifacts. Leading and trailing slashes are removed. Defaults to the bucket root.
variable "artifact_output_prefix" {
  description = "(Optional) S3 prefix for canary run artifacts. Defaults to the bucket root."
  type        = string
  default     = ""
  nullable    = false
}

# code_package_prefix: "upload/scripts" # (Optional) Nonempty prefix for uploaded code. Leading and trailing slashes are removed. Defaults to upload/scripts.
variable "code_package_prefix" {
  description = "(Optional) S3 prefix for uploaded canary code packages. Defaults to upload/scripts."
  type        = string
  default     = "upload/scripts"
  nullable    = false

  validation {
    condition     = trim(var.code_package_prefix, "/") != ""
    error_message = "code_package_prefix must not be empty after trimming leading and trailing slashes."
  }
}

## The scaffold uses the dependency bucket ID when artifact_bucket_dependency is enabled.
#
# artifacts_bucket: "" # (Optional) Existing S3 bucket for canary artifacts and code. Defaults to "".
variable "artifacts_bucket" {
  description = "(Optional) Existing S3 bucket for canary artifacts and code. Defaults to an empty string."
  type        = string
  default     = ""
  nullable    = false
}

## The scaffold disables bucket creation when artifact_bucket_dependency is enabled.
#
# create_artifacts_bucket: false # (Optional) Create an artifact bucket when an existing bucket is unavailable. Defaults to false.
variable "create_artifacts_bucket" {
  description = "(Optional) Create an S3 bucket for canary artifacts and code. Defaults to false. Enable when no existing bucket is supplied."
  type        = bool
  default     = false
}
