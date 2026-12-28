##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  secret_references = merge([
    for group in var.groups : {
      for index, secret in try(group.secrets, null)[*] : "${group.name}/${index}" => secret
    }
  ]...)

  group_secrets = {
    for group in var.groups : group.name => [
      for index, secret in try(group.secrets, null)[*] : {
        arn         = try(data.aws_secretsmanager_secret.canary["${group.name}/${index}"].arn, secret.arn)
        kms_key_arn = try(data.aws_kms_key.canary["${group.name}/${index}"].arn, secret.kms_key_arn, null)
      }
    ]
  }
}

data "aws_secretsmanager_secret" "canary" {
  for_each = {
    for ref, secret in local.secret_references : ref => coalesce(try(secret.id, null), try(secret.name, null))
    if(contains(keys(secret), "id") || contains(keys(secret), "name")) && try(secret.arn, null) == null
  }

  region = startswith(each.value, "arn:") ? split(":", each.value)[3] : null
  arn    = startswith(each.value, "arn:") ? each.value : null
  name   = startswith(each.value, "arn:") ? null : each.value
}

data "aws_kms_key" "canary" {
  for_each = {
    for ref, secret in local.secret_references : ref => coalesce(
      try(secret.kms_key_id, null),
      try("alias/${trimprefix(secret.kms_key_name, "alias/")}", null),
    )
    if try(secret.kms_key_id, null) != null || try(secret.kms_key_name, null) != null
  }

  region = startswith(each.value, "arn:") ? split(":", each.value)[3] : null
  key_id = each.value
}
