output "domain_id" {
  description = "SageMaker domain ID."
  value       = aws_sagemaker_domain.this.id
}

output "domain_arn" {
  description = "SageMaker domain ARN."
  value       = aws_sagemaker_domain.this.arn
}

output "domain_url" {
  description = "Studio domain URL (IAM auth)."
  value       = aws_sagemaker_domain.this.url
}

output "vpc_id" {
  value = aws_vpc.this.id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "bucket_name" {
  value = aws_s3_bucket.domain.id
}

output "kms_key_arn" {
  value = aws_kms_key.domain.arn
}

output "kms_alias" {
  value = aws_kms_alias.domain.name
}

output "execution_role_arns" {
  value = {
    domain     = aws_iam_role.exec_domain.arn
    mladmin    = aws_iam_role.exec_mladmin.arn
    mlengineer = aws_iam_role.exec_mlengineer.arn
    bedrock    = aws_iam_role.canvas_bedrock.arn
  }
}

output "iam_groups" {
  value = {
    ml_engineers = aws_iam_group.ml_engineers.name
    ml_admins    = aws_iam_group.ml_admins.name
  }
}

output "studio_users" {
  description = "Provisioned IAM users and Studio profiles (set Console passwords after apply)."
  value = {
    for name, cfg in var.studio_users : name => {
      persona           = cfg.persona
      iam_user          = aws_iam_user.studio[name].name
      group             = local.persona_to_group[cfg.persona]
      user_profile_name = aws_sagemaker_user_profile.studio[name].user_profile_name
      execution_role    = local.persona_to_exec_role[cfg.persona]
    }
  }
}

output "post_apply_checklist" {
  description = "Manual steps after terraform apply."
  value = [
    "Set Console passwords / MFA for IAM users in studio_users (no login_profile in TF).",
    "Bedrock model access / Marketplace subscribe (commercial regions) — see README.md Post-apply.",
    "Validate deny cross-Launch: mlengineer cannot CreatePresignedDomainUrl for mladmin.",
    "Fine-tune foundation models from Canvas remains unsupported in VPC-only.",
  ]
}
