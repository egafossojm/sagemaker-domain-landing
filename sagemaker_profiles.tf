# IAM mode: profile name = IAM username; studiouserid tag for Launch binding.
resource "aws_sagemaker_user_profile" "iam" {
  for_each = local.iam_studio_users

  domain_id         = aws_sagemaker_domain.this.id
  user_profile_name = each.key

  user_settings {
    execution_role  = local.persona_to_exec_role[each.value.persona]
    security_groups = [local.persona_to_sg[each.value.persona]]
  }

  tags = {
    studiouserid = each.key
    Persona      = each.value.persona
  }

  depends_on = [
    aws_iam_user_group_membership.studio,
    aws_iam_role_policy.exec_mlengineer,
    aws_iam_role_policy_attachment.mladmin_full,
  ]
}

# SSO mode: bind profile to existing IdC user; persona → exec role + SG at create time.
resource "aws_sagemaker_user_profile" "sso" {
  for_each = local.sso_studio_users

  domain_id         = aws_sagemaker_domain.this.id
  user_profile_name = each.key

  single_sign_on_user_identifier = "UserName"
  single_sign_on_user_value      = each.value.sso_username

  user_settings {
    execution_role  = local.persona_to_exec_role[each.value.persona]
    security_groups = [local.persona_to_sg[each.value.persona]]
  }

  tags = {
    Persona = each.value.persona
  }

  depends_on = [
    aws_ssoadmin_application_assignment.groups,
    aws_iam_role_policy.exec_mlengineer,
    aws_iam_role_policy_attachment.mladmin_full,
  ]
}
