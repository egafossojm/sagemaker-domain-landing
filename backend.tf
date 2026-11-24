# Remote state: S3 native lockfile (no DynamoDB).
# Docs: https://developer.hashicorp.com/terraform/language/backend/s3
terraform {
  #backend "s3" {
    #encrypt      = true
    #use_lockfile = true
    # Configure via: terraform init -backend-config=backend.hcl
    # bucket = "..."
    # key    = "sagemaker-domain-landing-iam/terraform.tfstate"
    # region = "us-west-2"
  #}
}
