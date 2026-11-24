# Launch binding: CreatePresignedDomainUrl only when studiouserid == aws:username.
# Do NOT templatefile this JSON — ${aws:username} must stay literal for IAM.
resource "aws_iam_policy" "launch_own_profile" {
  name        = "SageMakerStudioLaunchOwnProfile"
  description = "Allow Launch only for Studio profile tagged studiouserid=IAM username"
  policy      = file("${path.module}/policies/iam-user-launch-studiouserid.json")
}

resource "aws_iam_group" "ml_engineers" {
  name = "sm-ml-engineers"
}

resource "aws_iam_group" "ml_admins" {
  name = "sm-ml-admins"
}

resource "aws_iam_group_policy_attachment" "ml_engineers_launch" {
  group      = aws_iam_group.ml_engineers.name
  policy_arn = aws_iam_policy.launch_own_profile.arn
}

resource "aws_iam_group_policy_attachment" "ml_admins_launch" {
  group      = aws_iam_group.ml_admins.name
  policy_arn = aws_iam_policy.launch_own_profile.arn
}

locals {
  persona_to_group = {
    mlengineer = aws_iam_group.ml_engineers.name
    mladmin    = aws_iam_group.ml_admins.name
  }

  persona_to_exec_role = {
    mlengineer = aws_iam_role.exec_mlengineer.arn
    mladmin    = aws_iam_role.exec_mladmin.arn
  }

  persona_to_sg = {
    mlengineer = aws_security_group.user_mlengineer.id
    mladmin    = aws_security_group.user_mladmin.id
  }
}
