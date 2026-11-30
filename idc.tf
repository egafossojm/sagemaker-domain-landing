# IAM Identity Center: lookup existing groups by display name and assign to the domain app.
# Does not create IdC users or groups — they must already exist (IdP sync or console).

data "aws_ssoadmin_instances" "this" {
  provider = aws.idc
}

locals {
  idc_instance_arn      = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  idc_identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]
}

check "idc_organization_instance" {
  assert {
    condition     = local.idc_instance_arn != null && length(local.idc_instance_arn) > 0
    error_message = "An IAM Identity Center organization instance must be visible in idc_region."
  }
}

data "aws_identitystore_group" "by_name" {
  for_each = var.idc_group_names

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
  for_each = var.idc_group_names

  provider = aws.idc

  application_arn = aws_sagemaker_domain.this.single_sign_on_application_arn
  principal_id    = data.aws_identitystore_group.by_name[each.key].group_id
  principal_type  = "GROUP"
}
