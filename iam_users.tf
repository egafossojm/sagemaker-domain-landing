resource "aws_iam_user" "studio" {
  for_each = var.studio_users

  name = each.key
  path = "/"

  tags = {
    Persona = each.value.persona
  }
}

resource "aws_iam_user_group_membership" "studio" {
  for_each = var.studio_users

  user = aws_iam_user.studio[each.key].name
  groups = [
    local.persona_to_group[each.value.persona],
  ]
}

# Console passwords are intentionally NOT managed here (set after apply).
