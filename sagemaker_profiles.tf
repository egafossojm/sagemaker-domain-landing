# Optional: pre-create Studio profiles (persona exec role + SG).
# Access alone does not need this — IdC user in an assigned group + first portal login is enough.
resource "aws_sagemaker_user_profile" "studio" {
  for_each = var.studio_users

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
