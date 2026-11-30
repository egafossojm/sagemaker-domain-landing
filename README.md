# SageMaker Domain Landing

**Work product** — Amazon SageMaker AI landing zone (Studio + Canvas) with **VPC-only** networking, **CMK** encryption, ML personas, and selectable auth: **IAM** or **IAM Identity Center (SSO)**.

Infrastructure as Code: **Terraform** · S3 remote state with `use_lockfile` ([S3 backend docs](https://developer.hashicorp.com/terraform/language/backend/s3)).

## Problem

Quick setup / Unified Studio: managed internet, one oversized role, admins can open every profile. Canvas is not controlled in a private VPC. Auth model is often fixed too early (IAM vs IdC).

## Solution

| Capability | Detail |
|------------|--------|
| Network | Private VPC, **no NAT/IGW**, PrivateLink endpoints (Canvas core + `bedrock-runtime`) |
| Domain | `auth_mode` = `IAM` or `SSO` · `VpcOnly` · CMK · JupyterLab idle 60 · Canvas on custom S3 |
| Personas | Exec Domain / MLAdmin / MLEngineer + Canvas Bedrock role |
| IAM access | Groups + Launch policy; profiles tagged `studiouserid` |
| SSO access | `idc_group_names` (any display names) → assign domain app; SSO profiles with persona roles |
| Flexibility | One stack; choose `auth_mode` in tfvars, then `plan` / `apply` |

## Auth modes

| | IAM | SSO (Identity Center) |
|--|-----|------------------------|
| Who enters | IAM users + Console Launch | Access portal / IdP |
| Binding | `studiouserid` = `${aws:username}` | IdC groups + `sso_username` on profiles |
| Restrict Launch VPC/IP (UI door) | Yes (possible) | **Not supported** by AWS |
| Apps / compute (VpcOnly) | Your VPC | Your VPC |
| Users in Terraform | Creates IAM users | **Does not** create IdC users/groups — lookup + assign |

> **Immutable:** changing `auth_mode` IAM ↔ SSO **recreates** the domain. Stop Studio/Canvas apps first.

### Two doors (SSO + VpcOnly)

| Door | Question | SSO + VpcOnly |
|------|----------|---------------|
| **UI entry** | Who can *open* Studio? | Access portal / IdP — no native VPC/IP Launch restrict |
| **Apps / compute** | Where do JupyterLab / Canvas *run*? | Your VPC (PrivateLink, no NAT) |

## Personas

| Persona | IAM group (IAM mode) | Execution role |
|---------|----------------------|----------------|
| Default (domain) | — | `SageMaker-Exec-Domain` |
| ML Engineer | `sm-ml-engineers` | `SageMaker-Exec-MLEngineer` + Canvas managed policies |
| ML Admin | `sm-ml-admins` | `SageMaker-Exec-MLAdmin` (FullAccess + Canvas AIServices) |

SSO domain access uses **`idc_group_names`** (free-form IdC display names), not persona keys.

## Architecture

![Architecture](diagrams/architecture.png)

### Layers (IAM mode)

| Layer | Role |
|-------|------|
| IAM group | Holds `SageMakerStudioLaunchOwnProfile` |
| IAM user | Console login; `${aws:username}` |
| User profile | `studiouserid` tag + exec role + persona SG |
| VPC | Private only · PrivateLink · private DNS |
| CMK | Domain volumes + artifact bucket |

### Layers (SSO mode)

| Layer | Role |
|-------|------|
| IdC group (existing) | Looked up by display name; assigned to domain SSO app |
| IdC user (existing) | Access portal login |
| User profile | `single_sign_on_user_*` + exec role + persona SG |
| VPC / CMK | Same as IAM mode |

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
- [Add groups and users to a domain](https://docs.aws.amazon.com/sagemaker/latest/dg/domain-groups-add.html)

## Deliverables

- Terraform (network, SGs, VPCEs, KMS, S3, exec IAM, domain, IAM or SSO access path)
- Policy templates (`policies/`)
- Architecture diagram (`diagrams/architecture.png`)
- Outputs: `domain_id`, `auth_mode`, `studio_users`, post-apply checklist

## Expected outcomes

- Domain `VpcOnly` · Canvas + Bedrock role
- **IAM:** deny cross-Launch; onboard via `studio_users`
- **SSO:** IdC groups assigned to domain app; profiles created with correct persona roles
- Canvas FM fine-tune remains **out of scope** for VPC-only (see Limitations)

## Deployment

Backend: [S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3) — `use_lockfile = true` (native S3 locking; **no** DynamoDB table).

### Prerequisites

- Terraform **>= 1.10**
- Admin AWS credentials (`iam:PassRole` to SageMaker roles; create VPC/KMS/S3/IAM/SageMaker)
- Single domain Region (e.g. `us-west-2`)
- S3 **state** bucket (versioning **on**, recommended) with permissions on the state object **and** `*.tflock`
- **SSO only:** Organizations + **organization** Identity Center instance; target groups already exist (names in `idc_group_names`); IdC users exist for each `sso_username`

### Configuration

```bash
cp terraform.tfvars.example terraform.tfvars
# Set auth_mode = "IAM" or "SSO", then studio_users / idc_group_names…

cp backend.hcl.example backend.hcl
# bucket / key / region for state
```

#### IAM example

```hcl
auth_mode = "IAM"
studio_users = {
  mlengineer = { persona = "mlengineer" }
  mladmin    = { persona = "mladmin" }
}
```

#### SSO example

```hcl
auth_mode  = "SSO"
idc_region = "us-east-1"  # if IdC home region ≠ aws_region

# Any existing IdC display names (client-specific OK)
idc_group_names = ["Acme-SageMaker-Users", "Acme-ML-Admins"]

studio_users = {
  jane = { persona = "mlengineer", sso_username = "jane@example.com" }
  bob  = { persona = "mladmin",    sso_username = "bob@example.com" }
}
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

#### IAM — Console passwords

IAM users are created **without** `login_profile`. For each key in `studio_users`:

```bash
aws iam create-login-profile \
  --user-name mlengineer \
  --password 'CHANGE_ME' \
  --password-reset-required
```

Both IAM groups attach AWS managed `IAMUserChangePassword` so users can reset their own password at first sign-in. Enable MFA per your account policy.

#### IAM — Launch binding test

1. Sign in as `mlengineer` → Launch profile `mlengineer` → OK.
2. Launch `mladmin` → AccessDenied on `CreatePresignedDomainUrl`.
3. Mirror the test for `mladmin`.

#### SSO — Access portal

1. Open the **AWS access portal** (not root Console Launch).
2. Confirm the SageMaker domain app appears for members of the assigned IdC groups.
3. Sign in once per demo user; profiles from `studio_users` already have persona exec roles / SGs.

#### Bedrock model access

Commercial Regions: no classic “Model access” page — see [Request access to models](https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html).

1. Admin identity: `aws-marketplace:Subscribe` / `ViewSubscriptions` / `Unsubscribe` for first-time enablement.
2. Bedrock → Model catalog → playground (first invoke).
3. Anthropic (&lt; Opus 4.7): FTU form if required.
4. Smoke-test Canvas Ready-to-use via the `bedrock-runtime` VPC endpoint.

**Fine-tuning** foundation models from Canvas in VPC-only: **not supported** (no customization VPC endpoints).

### Add / remove a user

**IAM:** edit `studio_users` (key = IAM username) → apply.

**SSO:** ensure the IdC user exists and is in the right group; add a `studio_users` entry with `sso_username` → apply. To offboard: remove map entry (and remove from IdC group in your IdP/IdC).

```bash
terraform apply
```

Stop apps/spaces on that profile first if needed.

### Tear-down

```bash
# Stop Canvas / JupyterLab apps in the Console first
terraform destroy
```

Interface endpoints are billed while they exist — destroy removes them.

### Rename note

This directory was previously `sagemaker-domain-landing-iam`. Remote state is unchanged if `backend.hcl` `key` stays the same.

## Limitations (production)

### Auth mode switch

Changing `auth_mode` IAM ↔ SSO recreates the domain. Stop Studio/Canvas apps first. Plan will force-replace the domain.

### Profile list visibility (IAM)

SageMaker `List*` APIs (**including `ListUserProfiles`**) do **not** support IAM resource-level / tag filters ([permissions reference](https://docs.aws.amazon.com/sagemaker/latest/dg/api-permissions-reference.html)).

Result: a user with the Launch policy can **see** every profile in the domain in the Console, but can only **open** their own (`CreatePresignedDomainUrl` + `studiouserid`).

### SSO UI entry vs apps

SSO + VpcOnly isolates **apps/data** in your VPC; it does **not** lock the **UI entry** door to a corporate network (no CreatePresignedDomainUrl VPC/IP condition like IAM).

### Canvas fine-tune in VPC-only

Amazon Bedrock does **not** expose VPC endpoints for model customization APIs. Fine-tuning foundation models from Canvas **without internet** is unsupported ([canvas-vpc](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)).

Invoke / Ready-to-use via `bedrock-runtime` works with PrivateLink.

### IAM passwords / IdC users

IAM Console passwords and IdC directory users/groups are **not** managed by Terraform (secrets / IdP ownership).

### Bedrock model access

Marketplace subscription / Anthropic FTU is outside Terraform (account / org).

### Cost

Interface endpoints are billed per hour × AZ while they exist. Stop spaces/apps when idle.

## Out of scope (Terraform)

- IAM Console passwords (set after apply)
- Creating / syncing Identity Center users and groups
- IdC permission sets for AWS Console access
- Bedrock model access / Marketplace (manual — see Post-apply)
