# Terraform deployment

Backend reference: [S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3) — `use_lockfile = true` (native S3 locking; **no** DynamoDB table).

## Prerequisites

- Terraform **>= 1.10**
- Admin AWS credentials (`iam:PassRole` to SageMaker roles; create VPC/KMS/S3/IAM/SageMaker)
- Single Region (e.g. `us-west-2`)
- S3 **state** bucket (versioning **on**, recommended) with permissions on the state object **and** `*.tflock`

## 1. Configuration

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit studio_users, region, name_prefix…

cp backend.hcl.example backend.hcl
# bucket / key / region for state
```

Smoke test **without** remote state:

```bash
terraform init -backend=false
```

Production:

```bash
terraform init -backend-config=backend.hcl
```

## 2. Plan / Apply

```bash
terraform plan -out=tfplan
terraform apply tfplan
```

Typical runtime: several minutes (interface endpoints + domain `InService`).

## 3. Post-apply (manual)

### Console passwords

IAM users are created **without** `login_profile`. For each key in `studio_users`:

```bash
aws iam create-login-profile \
  --user-name mlengineer \
  --password 'CHANGE_ME' \
  --password-reset-required
```

Enable MFA per your account policy.

### Bedrock model access

Commercial Regions: no classic “Model access” page — see [Request access to models](https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html).

1. Admin identity: `aws-marketplace:Subscribe` / `ViewSubscriptions` / `Unsubscribe` for first-time enablement.
2. Bedrock → Model catalog → playground (first invoke).
3. Anthropic (&lt; Opus 4.7): FTU form if required.
4. Smoke-test Canvas Ready-to-use via the `bedrock-runtime` VPC endpoint.

**Fine-tuning** foundation models from Canvas in VPC-only: **not supported** (no customization VPC endpoints).

### Launch binding test

1. Sign in as `mlengineer` → Launch profile `mlengineer` → OK.
2. Launch `mladmin` → AccessDenied on `CreatePresignedDomainUrl`.
3. Mirror the test for `mladmin`.

## 4. Add / remove a user

Edit `studio_users` in `terraform.tfvars`:

```hcl
studio_users = {
  mlengineer = { persona = "mlengineer" }
  mladmin    = { persona = "mladmin" }
  jane.doe   = { persona = "mlengineer" }  # add
}
```

```bash
terraform apply
```

To **remove**: delete the map entry → apply (destroys Studio profile, then IAM user). Stop apps/spaces on that profile first if needed.

## 5. Tear-down

```bash
# Stop Canvas / JupyterLab apps in the Console first
terraform destroy
```

Interface endpoints are billed while they exist — destroy removes them.
