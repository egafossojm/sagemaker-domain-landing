resource "aws_kms_key" "domain" {
  description             = "CMK for ${var.domain_name} (EFS/spaces + S3 artifacts)"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Id      = "${var.name_prefix}-domain-key"
    Statement = [
      {
        Sid    = "EnableRootAccountAdmin"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${local.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "AllowSageMakerServiceGrant"
        Effect = "Allow"
        Principal = {
          Service = "sagemaker.amazonaws.com"
        }
        Action   = "kms:CreateGrant"
        Resource = "*"
        Condition = {
          Bool = {
            "kms:GrantIsForAWSResource" = "true"
          }
        }
      },
      {
        Sid    = "AllowExecutionRolesUse"
        Effect = "Allow"
        Principal = {
          AWS = [
            aws_iam_role.exec_domain.arn,
            aws_iam_role.exec_mladmin.arn,
            aws_iam_role.exec_mlengineer.arn,
          ]
        }
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey",
          "kms:Encrypt",
          "kms:GenerateDataKey*",
        ]
        Resource = "*"
      },
      {
        Sid    = "AllowExecutionRolesGrant"
        Effect = "Allow"
        Principal = {
          AWS = [
            aws_iam_role.exec_domain.arn,
            aws_iam_role.exec_mladmin.arn,
            aws_iam_role.exec_mlengineer.arn,
          ]
        }
        Action   = "kms:CreateGrant"
        Resource = "*"
        Condition = {
          Bool = {
            "kms:GrantIsForAWSResource" = "true"
          }
        }
      },
    ]
  })
}

resource "aws_kms_alias" "domain" {
  name          = "alias/${var.name_prefix}-domain"
  target_key_id = aws_kms_key.domain.key_id
}
