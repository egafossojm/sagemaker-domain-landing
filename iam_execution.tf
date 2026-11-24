data "aws_iam_policy_document" "sagemaker_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["sagemaker.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "exec_domain" {
  name               = "SageMaker-Exec-Domain"
  assume_role_policy = data.aws_iam_policy_document.sagemaker_assume.json
}

resource "aws_iam_role" "exec_mladmin" {
  name               = "SageMaker-Exec-MLAdmin"
  assume_role_policy = data.aws_iam_policy_document.sagemaker_assume.json
}

resource "aws_iam_role" "exec_mlengineer" {
  name               = "SageMaker-Exec-MLEngineer"
  assume_role_policy = data.aws_iam_policy_document.sagemaker_assume.json
}

resource "aws_iam_role_policy" "exec_domain" {
  name = "exec-domain-inline"
  role = aws_iam_role.exec_domain.id
  policy = templatefile("${path.module}/policies/exec-domain.json.tftpl", {
    account_id  = local.account_id
    region      = local.region
    bucket_name = local.bucket_name
    kms_key_arn = aws_kms_key.domain.arn
  })
}

resource "aws_iam_role_policy" "exec_mlengineer" {
  name = "exec-mlengineer-inline"
  role = aws_iam_role.exec_mlengineer.id
  policy = templatefile("${path.module}/policies/exec-mlengineer.json.tftpl", {
    account_id  = local.account_id
    region      = local.region
    bucket_name = local.bucket_name
    kms_key_arn = aws_kms_key.domain.arn
  })
}

resource "aws_iam_role_policy_attachment" "mladmin_full" {
  role       = aws_iam_role.exec_mladmin.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSageMakerFullAccess"
}

resource "aws_iam_role_policy_attachment" "mladmin_canvas_ai" {
  role       = aws_iam_role.exec_mladmin.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSageMakerCanvasAIServicesAccess"
}

resource "aws_iam_role_policy_attachment" "mlengineer_canvas_full" {
  role       = aws_iam_role.exec_mlengineer.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSageMakerCanvasFullAccess"
}

resource "aws_iam_role_policy_attachment" "mlengineer_canvas_ai" {
  role       = aws_iam_role.exec_mlengineer.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSageMakerCanvasAIServicesAccess"
}

# PassRole for domain/profile create (admin apply principal needs this separately).
# Execution roles trust sagemaker.amazonaws.com only.
