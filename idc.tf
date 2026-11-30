# IAM Identity Center (auth_mode=SSO): lookup existing groups by display name and assign to the domain app.
# Does not create IdC users or groups — they must already exist (IdP sync or console).

data "aws_ssoadmin_instances" "this" {
  count    = local.is_sso ? 1 : 0
  provider = aws.idc
}

locals {
  idc_instance_arn      = local.is_sso ? tolist(data.aws_ssoadmin_instances.this[0].arns)[0] : null
  idc_identity_store_id = local.is_sso ? tolist(data.aws_ssoadmin_instances.this[0].identity_store_ids)[0] : null
}

check "idc_organization_instance" {
  assert {
    condition     = !local.is_sso || local.idc_instance_arn != null
    error_message = "auth_mode=SSO requires an IAM Identity Center organization instance visible in idc_region."
  }
}

data "aws_identitystore_group" "by_name" {
  for_each = local.is_sso ? var.idc_group_names : toset([])

  provider          = aws.idc
  identity_store_id = local.idc_identity_store_id

  alternate_identifier {
    unique_attribute {
      attribute_path  = "DisplayName"
      attribute_value = each.key
    }
  }
}

resource "aws_ssoadmin_application_assignment" "groups" {
  for_each = local.is_sso ? var.idc_group_names : toset([])

  provider = aws.idc

  application_arn = aws_sagemaker_domain.this.single_sign_on_application_arn
  principal_id    = data.aws_identitystore_group.by_name[each.key].group_id
  principal_type  = "GROUP"
}
