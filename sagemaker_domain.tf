resource "aws_sagemaker_domain" "this" {
  domain_name             = var.domain_name
  auth_mode               = "SSO"
  vpc_id                  = aws_vpc.this.id
  subnet_ids              = aws_subnet.private[*].id
  app_network_access_type = "VpcOnly"
  kms_key_id              = aws_kms_key.domain.arn

  default_user_settings {
    execution_role    = aws_iam_role.exec_domain.arn
    security_groups   = [aws_security_group.domain.id]
    studio_web_portal = "ENABLED"

    # Explicit block avoids perpetual plan drift on empty studio_web_portal_settings {}.
    # Visible: JupyterLab, Canvas, CodeEditor, TensorBoard. Hide Classic / RStudio / Profiler.
    studio_web_portal_settings {
      hidden_app_types = [
        "JupyterServer",
        "RStudioServerPro",
        "RSessionGateway",
        "DetailedProfiler",
      ]
    }

    space_storage_settings {
      default_ebs_storage_settings {
        default_ebs_volume_size_in_gb = var.default_ebs_size_gb
        maximum_ebs_volume_size_in_gb = var.max_ebs_size_gb
      }
    }

    jupyter_lab_app_settings {
      app_lifecycle_management {
        idle_settings {
          lifecycle_management    = "ENABLED"
          idle_timeout_in_minutes = var.jupyter_idle_minutes
          # Keep idle fixed (no per-user custom timeout)
          max_idle_timeout_in_minutes = var.jupyter_idle_minutes
          min_idle_timeout_in_minutes = var.jupyter_idle_minutes
        }
      }
    }

    canvas_app_settings {
      direct_deploy_settings {
        status = "ENABLED"
      }
      model_register_settings {
        status = "ENABLED"
      }
      emr_serverless_settings {
        status = "DISABLED"
      }
      workspace_settings {
        s3_artifact_path = "s3://${aws_s3_bucket.domain.id}/"
        s3_kms_key_id    = aws_kms_key.domain.arn
      }
      generative_ai_settings {
        amazon_bedrock_role_arn = aws_iam_role.canvas_bedrock.arn
      }
    }

    sharing_settings {
      notebook_output_option = "Allowed"
      s3_output_path         = "s3://${aws_s3_bucket.domain.id}/sharing"
      s3_kms_key_id          = aws_kms_key.domain.arn
    }
  }

  default_space_settings {
    execution_role  = aws_iam_role.exec_domain.arn
    security_groups = [aws_security_group.domain.id]
  }

  domain_settings {
    security_group_ids = [aws_security_group.domain.id]
  }

  retention_policy {
    home_efs_file_system = "Delete"
  }

  tags = {
    Name = var.domain_name
  }

  depends_on = [
    aws_vpc_endpoint.s3,
    aws_vpc_endpoint.interface,
    aws_iam_role_policy.exec_domain,
  ]
}
