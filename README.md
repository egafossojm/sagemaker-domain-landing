# SageMaker Domain Landing IAM

**Work product** — Amazon SageMaker AI landing zone (Studio + Canvas) with **VPC-only** networking, **IAM** auth, **CMK** encryption, ML personas, and Launch binding via `studiouserid`.

Infrastructure as Code: **Terraform** · S3 remote state with `use_lockfile` ([S3 backend docs](https://developer.hashicorp.com/terraform/language/backend/s3)).

## Problem

Quick setup / Unified Studio: managed internet, one oversized role, admins can open every profile. Canvas is not controlled in a private VPC. User onboarding is fragile.

## Solution

| Capability | Detail |
|------------|--------|
| Network | Private VPC, **no NAT/IGW**, PrivateLink endpoints (Canvas core + `bedrock-runtime`) |
| Domain | IAM auth · `VpcOnly` · CMK · JupyterLab idle 60 · Canvas storage on custom S3 |
| Personas | Exec Domain / MLAdmin / MLEngineer + Canvas Bedrock role |
| Access | IAM groups + Launch policy; profiles tagged `studiouserid` |
| Flexibility | `studio_users` map → add/remove a user with `terraform apply` |

## Personas

| Persona | IAM group | Execution role |
|---------|-----------|----------------|
| Default (domain) | — | `SageMaker-Exec-Domain` |
| ML Engineer | `sm-ml-engineers` | `SageMaker-Exec-MLEngineer` + Canvas managed policies |
| ML Admin | `sm-ml-admins` | `SageMaker-Exec-MLAdmin` (FullAccess + Canvas AIServices) |

## Architecture

![Architecture](diagrams/architecture.png)

```mermaid
flowchart LR
  User[IAM_user] -->|Launch_studiouserid| Profile[Studio_profile]
  Profile --> Exec[Execution_role]
  Profile --> Canvas[Canvas_app]
  Canvas --> VPCE[Interface_VPCE]
  VPCE --> BedrockRT[bedrock-runtime]
  Canvas --> BedrockRole[CanvasBedrockRole]
  BedrockRole --> BedrockRT
  Canvas --> S3[S3_lab_CMK]
  Profile --> EFS[EFS_CMK]
```

### Layers

| Layer | Role |
|-------|------|
| IAM group | Holds `SageMakerStudioLaunchOwnProfile` |
| IAM user | Console login; `${aws:username}` |
| User profile | `studiouserid` tag + exec role + persona SG |
| VPC | Private only · PrivateLink · private DNS |
| CMK | Domain volumes + artifact bucket |

### Interface endpoints (selected)

- `com.amazonaws.<region>.sagemaker.api` / `runtime`
- `aws.sagemaker.<region>.notebook` · `aws.sagemaker.<region>.studio`
- `com.amazonaws.<region>.bedrock-runtime`
- STS, Logs, Monitoring, ECR, EC2, Application Auto Scaling, KMS, Data Science Assistant

S3 gateway: Canvas **basic + GenAI** policy (`jumpstart-cache-prod`, `fmeval`).

### AWS references

- [Configure Canvas in a VPC without internet](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)
- [AWS services PrivateLink](https://docs.aws.amazon.com/vpc/latest/privatelink/aws-services-privatelink-support.html)
- [Notebook interface endpoint](https://docs.aws.amazon.com/sagemaker/latest/dg/notebook-interface-endpoint.html) (`aws.sagemaker.region.notebook`)

## Deliverables

- Terraform (network, SGs, VPCEs, KMS, S3, IAM, domain, users/profiles)
- Policy templates (`policies/`)
- Architecture diagram (`diagrams/architecture.png`)
- Outputs: `domain_id`, `studio_users`, post-apply checklist

## Expected outcomes

- Domain `VpcOnly` · Canvas + Bedrock role
- Deny cross-Launch (opening another user’s profile → AccessDenied)
- Onboarding: edit `studio_users`, then apply
- Canvas FM fine-tune remains **out of scope** for VPC-only (see Limitations)

## Deployment

Backend: [S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3) — `use_lockfile = true` (native S3 locking; **no** DynamoDB table).

### Prerequisites

- Terraform **>= 1.10**
- Admin AWS credentials (`iam:PassRole` to SageMaker roles; create VPC/KMS/S3/IAM/SageMaker)
- Single Region (e.g. `us-west-2`)
- S3 **state** bucket (versioning **on**, recommended) with permissions on the state object **and** `*.tflock`

### Configuration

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

### Plan / Apply

```bash
terraform plan -out=tfplan
terraform apply tfplan
```

Typical runtime: several minutes (interface endpoints + domain `InService`).

### Post-apply (manual)

#### Console passwords

IAM users are created **without** `login_profile`. For each key in `studio_users`:

```bash
aws iam create-login-profile \
  --user-name mlengineer \
  --password 'CHANGE_ME' \
  --password-reset-required
```

Enable MFA per your account policy.

#### Bedrock model access

Commercial Regions: no classic “Model access” page — see [Request access to models](https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html).

1. Admin identity: `aws-marketplace:Subscribe` / `ViewSubscriptions` / `Unsubscribe` for first-time enablement.
2. Bedrock → Model catalog → playground (first invoke).
3. Anthropic (&lt; Opus 4.7): FTU form if required.
4. Smoke-test Canvas Ready-to-use via the `bedrock-runtime` VPC endpoint.

**Fine-tuning** foundation models from Canvas in VPC-only: **not supported** (no customization VPC endpoints).

#### Launch binding test

1. Sign in as `mlengineer` → Launch profile `mlengineer` → OK.
2. Launch `mladmin` → AccessDenied on `CreatePresignedDomainUrl`.
3. Mirror the test for `mladmin`.

### Add / remove a user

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

### Tear-down

```bash
# Stop Canvas / JupyterLab apps in the Console first
terraform destroy
```

Interface endpoints are billed while they exist — destroy removes them.

## Limitations (production)

### Profile list visibility

SageMaker `List*` APIs (**including `ListUserProfiles`**) do **not** support IAM resource-level / tag filters ([permissions reference](https://docs.aws.amazon.com/sagemaker/latest/dg/api-permissions-reference.html)).

Result: a user with the Launch policy can **see** every profile in the domain in the Console, but can only **open** their own (`CreatePresignedDomainUrl` + `studiouserid`).

Exposure is metadata (names), not kernels / the wrong execution role — if the cross-Launch deny test passes.

### Canvas fine-tune in VPC-only

Amazon Bedrock does **not** expose VPC endpoints for model customization APIs. Fine-tuning foundation models from Canvas **without internet** is unsupported ([canvas-vpc](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)).

Invoke / Ready-to-use via `bedrock-runtime` works with PrivateLink.

### IAM passwords

Not managed by Terraform (avoids secrets in state). Set via Console/CLI after apply.

### Bedrock model access

Marketplace subscription / Anthropic FTU is outside Terraform (account / org).

### Cost

Interface endpoints are billed per hour × AZ while they exist. Stop spaces/apps when idle.

## Out of scope (Terraform)

- IAM Console passwords (set after apply)
- Bedrock model access / Marketplace (manual — see Post-apply)
