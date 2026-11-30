data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region

  is_iam = var.auth_mode == "IAM"
  is_sso = var.auth_mode == "SSO"

  iam_studio_users = local.is_iam ? var.studio_users : {}
  sso_studio_users = local.is_sso ? var.studio_users : {}

  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  bucket_name = "${var.name_prefix}-domain-${local.account_id}"

  persona_to_exec_role = {
    mlengineer = aws_iam_role.exec_mlengineer.arn
    mladmin    = aws_iam_role.exec_mladmin.arn
  }

  persona_to_sg = {
    mlengineer = aws_security_group.user_mlengineer.id
    mladmin    = aws_security_group.user_mladmin.id
  }

  # Interface VPC endpoints (Canvas/Studio core, VPC-only).
  # Notebook/studio use aws.sagemaker.<region>.* — not com.amazonaws.*sagemaker.notebook
  # Ref: https://docs.aws.amazon.com/vpc/latest/privatelink/aws-services-privatelink-support.html
  # Ref: https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html
  interface_endpoints = {
    sagemaker_api      = "com.amazonaws.${local.region}.sagemaker.api"
    sagemaker_runtime  = "com.amazonaws.${local.region}.sagemaker.runtime"
    sagemaker_notebook = "aws.sagemaker.${local.region}.notebook"
    sagemaker_studio   = "aws.sagemaker.${local.region}.studio"
    sagemaker_dsa      = "com.amazonaws.${local.region}.sagemaker-data-science-assistant"
    bedrock_runtime    = "com.amazonaws.${local.region}.bedrock-runtime"
    sts                = "com.amazonaws.${local.region}.sts"
    logs               = "com.amazonaws.${local.region}.logs"
    monitoring         = "com.amazonaws.${local.region}.monitoring"
    ecr_api            = "com.amazonaws.${local.region}.ecr.api"
    ecr_dkr            = "com.amazonaws.${local.region}.ecr.dkr"
    ec2                = "com.amazonaws.${local.region}.ec2"
    autoscaling        = "com.amazonaws.${local.region}.application-autoscaling"
    kms                = "com.amazonaws.${local.region}.kms"
  }
}
