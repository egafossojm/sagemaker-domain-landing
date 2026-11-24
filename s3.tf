resource "aws_s3_bucket" "domain" {
  bucket = local.bucket_name

  tags = { Name = local.bucket_name }
}

resource "aws_s3_bucket_public_access_block" "domain" {
  bucket = aws_s3_bucket.domain.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "domain" {
  bucket = aws_s3_bucket.domain.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.domain.arn
    }
    bucket_key_enabled = true
  }
}

# Canvas local file upload CORS (lab gate ON).
# Origins: https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-set-up-cors.html patterns used by Studio/Canvas.
resource "aws_s3_bucket_cors_configuration" "domain" {
  bucket = aws_s3_bucket.domain.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["POST", "PUT", "GET", "HEAD", "DELETE"]
    allowed_origins = ["https://*.sagemaker.aws"]
    expose_headers = [
      "ETag",
      "x-amz-delete-marker",
      "x-amz-id-2",
      "x-amz-request-id",
      "x-amz-server-side-encryption",
      "x-amz-version-id",
    ]
  }
}
