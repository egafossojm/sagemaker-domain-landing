# Remote state: S3 native lockfile (no DynamoDB).
# Docs: https://developer.hashicorp.com/terraform/language/backend/s3
#
# Partial config — pass bucket/key/region at init:
#   terraform init -backend-config=backend.hcl
#
# Local-only smoke (no remote state):
#   terraform init -backend=false + comment terraform bloc config
terraform {
  backend "s3" {
    encrypt      = true
    use_lockfile = true
  }
}
