output "auth_mode" {
  description = "Domain auth mode (IAM or SSO)."
  value       = var.auth_mode
}

output "domain_id" {
  description = "SageMaker domain ID."
  value       = aws_sagemaker_domain.this.id
}

output "domain_arn" {
  description = "SageMaker domain ARN."
  value       = aws_sagemaker_domain.this.arn
}

output "domain_url" {
  description = "Studio domain URL (IAM Launch / Console). For SSO, use the AWS access portal."
  value       = aws_sagemaker_domain.this.url
}

output "sso_application_arn" {
  description = "IdC application ARN for the domain (SSO mode only)."
  value       = local.is_sso ? aws_sagemaker_domain.this.single_sign_on_application_arn : null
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
  description = "IAM groups for Launch binding (IAM mode only)."
  value = local.is_iam ? {
    ml_engineers = aws_iam_group.ml_engineers[0].name
    ml_admins    = aws_iam_group.ml_admins[0].name
  } : null
}

output "idc_group_ids" {
  description = "Looked-up Identity Center group IDs keyed by display name (SSO mode only)."
  value = local.is_sso ? {
    for name, g in data.aws_identitystore_group.by_name : name => g.group_id
  } : null
}

output "studio_users" {
  description = "Provisioned Studio profiles (and IAM users when auth_mode=IAM)."
  value = local.is_iam ? {
    for name, cfg in local.iam_studio_users : name => {
      persona           = cfg.persona
      iam_user          = aws_iam_user.studio[name].name
      group             = local.persona_to_iam_group[cfg.persona]
      user_profile_name = aws_sagemaker_user_profile.iam[name].user_profile_name
      execution_role    = local.persona_to_exec_role[cfg.persona]
    }
    } : {
    for name, cfg in local.sso_studio_users : name => {
      persona           = cfg.persona
      sso_username      = cfg.sso_username
      user_profile_name = aws_sagemaker_user_profile.sso[name].user_profile_name
      execution_role    = local.persona_to_exec_role[cfg.persona]
    }
  }
}

output "post_apply_checklist" {
  description = "Manual steps after terraform apply (depends on auth_mode)."
  value = concat(
    [
      "Bedrock model access / Marketplace subscribe (commercial regions) — see README.md Post-apply.",
      "Fine-tune foundation models from Canvas remains unsupported in VPC-only.",
    ],
    local.is_iam ? [
      "Set Console passwords / MFA for IAM users in studio_users (no login_profile in TF).",
      "Validate deny cross-Launch: mlengineer cannot CreatePresignedDomainUrl for mladmin.",
      ] : [
      "Open Studio via the AWS access portal (not IAM Console Launch).",
      "Confirm IdC group members see the SageMaker domain app tile.",
      "Note: SSO + VpcOnly does not restrict UI entry by VPC/IP (apps stay private).",
    ],
  )
}
