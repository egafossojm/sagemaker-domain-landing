data "aws_iam_policy_document" "bedrock_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["bedrock.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "canvas_bedrock" {
  name               = "AmazonSageMakerCanvasBedrockRole-${var.name_prefix}"
  assume_role_policy = data.aws_iam_policy_document.bedrock_assume.json
}

resource "aws_iam_role_policy_attachment" "canvas_bedrock" {
  role       = aws_iam_role.canvas_bedrock.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSageMakerCanvasBedrockAccess"
}
