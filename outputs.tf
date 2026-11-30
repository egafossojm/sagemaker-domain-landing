output "domain_id" {
  description = "SageMaker domain ID."
  value       = aws_sagemaker_domain.this.id
}

output "domain_arn" {
  description = "SageMaker domain ARN."
  value       = aws_sagemaker_domain.this.arn
}

output "domain_url" {
  description = "Studio domain URL (use the AWS access portal for daily SSO access)."
  value       = aws_sagemaker_domain.this.url
}

output "sso_application_arn" {
  description = "Identity Center application ARN for the domain."
  value       = aws_sagemaker_domain.this.single_sign_on_application_arn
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

output "idc_group_ids" {
  description = "Looked-up Identity Center group IDs keyed by display name."
  value = {
    for name, g in data.aws_identitystore_group.by_name : name => g.group_id
  }
}

output "studio_users" {
  description = "Studio profiles bound to IdC users."
  value = {
    for name, cfg in var.studio_users : name => {
      persona           = cfg.persona
      sso_username      = cfg.sso_username
      user_profile_name = aws_sagemaker_user_profile.studio[name].user_profile_name
      execution_role    = local.persona_to_exec_role[cfg.persona]
    }
  }
}

output "post_apply_checklist" {
  description = "Manual steps after terraform apply."
  value = [
    "Onboard: create IdC user → add to an assigned idc_group_names group (required for the SageMaker tile) → open Studio via access portal.",
    "Optional: studio_users pre-binds persona exec roles; otherwise first successful Studio open uses domain default role.",
    "Bedrock model access / Marketplace subscribe (commercial regions) — see README.md Post-apply.",
    "Note: SSO + VpcOnly does not restrict UI entry by VPC/IP (apps stay private).",
    "Fine-tune foundation models from Canvas remains unsupported in VPC-only.",
  ]
}
