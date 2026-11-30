# Launch binding (IAM mode only): CreatePresignedDomainUrl when studiouserid == aws:username.
# Do NOT templatefile this JSON — ${aws:username} must stay literal for IAM.

resource "aws_iam_policy" "launch_own_profile" {
  count = local.is_iam ? 1 : 0

  name        = "SageMakerStudioLaunchOwnProfile"
  description = "Allow Launch only for Studio profile tagged studiouserid=IAM username"
  policy      = file("${path.module}/policies/iam-user-launch-studiouserid.json")
}

resource "aws_iam_group" "ml_engineers" {
  count = local.is_iam ? 1 : 0
  name  = "sm-ml-engineers"
}

resource "aws_iam_group" "ml_admins" {
  count = local.is_iam ? 1 : 0
  name  = "sm-ml-admins"
}

resource "aws_iam_group_policy_attachment" "ml_engineers_launch" {
  count = local.is_iam ? 1 : 0

  group      = aws_iam_group.ml_engineers[0].name
  policy_arn = aws_iam_policy.launch_own_profile[0].arn
}

resource "aws_iam_group_policy_attachment" "ml_admins_launch" {
  count = local.is_iam ? 1 : 0

  group      = aws_iam_group.ml_admins[0].name
  policy_arn = aws_iam_policy.launch_own_profile[0].arn
}

# Self-service password change (needed after create-login-profile --password-reset-required).
resource "aws_iam_group_policy_attachment" "ml_engineers_change_password" {
  count = local.is_iam ? 1 : 0

  group      = aws_iam_group.ml_engineers[0].name
  policy_arn = "arn:aws:iam::aws:policy/IAMUserChangePassword"
}

resource "aws_iam_group_policy_attachment" "ml_admins_change_password" {
  count = local.is_iam ? 1 : 0

  group      = aws_iam_group.ml_admins[0].name
  policy_arn = "arn:aws:iam::aws:policy/IAMUserChangePassword"
}

locals {
  persona_to_iam_group = local.is_iam ? {
    mlengineer = aws_iam_group.ml_engineers[0].name
    mladmin    = aws_iam_group.ml_admins[0].name
  } : {}
}
