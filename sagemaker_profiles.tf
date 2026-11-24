resource "aws_sagemaker_user_profile" "studio" {
  for_each = var.studio_users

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
