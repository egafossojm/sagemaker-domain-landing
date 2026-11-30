# IAM Console users (auth_mode=IAM only). Passwords are set after apply.

resource "aws_iam_user" "studio" {
  for_each = local.iam_studio_users

  name = each.key
  path = "/"

  tags = {
    Persona = each.value.persona
  }
}

resource "aws_iam_user_group_membership" "studio" {
  for_each = local.iam_studio_users

  user = aws_iam_user.studio[each.key].name
  groups = [
    local.persona_to_iam_group[each.value.persona],
  ]
}
