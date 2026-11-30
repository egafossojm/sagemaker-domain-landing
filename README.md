# SageMaker Domain Landing

**Work product** — Amazon SageMaker AI landing zone (Studio + Canvas) with **VPC-only** networking, **CMK** encryption, ML personas, and **IAM Identity Center (SSO)** workforce access.

Infrastructure as Code: **Terraform** · S3 remote state with `use_lockfile` ([S3 backend docs](https://developer.hashicorp.com/terraform/language/backend/s3)).

## Problem

Quick setup / Unified Studio: managed internet, one oversized role, weak private networking for Canvas. Enterprise workforce already lives on an IdP / Identity Center — Studio must fit that model without exposing notebook compute to the public internet.

## Solution

| Capability | Detail |
|------------|--------|
| Network | Private VPC, **no NAT/IGW**, PrivateLink endpoints (Canvas core + `bedrock-runtime`) |
| Domain | `AuthMode=SSO` · `VpcOnly` · CMK · JupyterLab idle 60 · Canvas · Code Editor · TensorBoard · portal hides Classic/RStudio |
| Personas | Exec Domain / MLAdmin / MLEngineer + Canvas Bedrock role |
| Access | Existing IdC groups (`idc_group_names`) assigned to the domain app |
| Onboarding | Create IdC user → add to an assigned group → open Studio via access portal |

## Auth (Identity Center)

Prerequisites: AWS Organizations + **organization** Identity Center instance. Groups already exist (IdP sync or console) — this module **looks them up** and assigns them to the SageMaker domain application.

**To open Studio (required):** IdC user **must** be in at least one group listed in `idc_group_names` (those groups are assigned to the domain app). Without that membership, the access portal shows **0 applications** — no SageMaker tile.

**After** they can open the app: the first successful Studio open auto-creates a user profile (domain default execution role), unless you pre-created one with optional `studio_users`.

| Concept | Role |
|---------|------|
| IdC group membership | **Required** — sees the SageMaker tile in the access portal |
| Studio profile | Created on first successful open, **or** pre-created via optional `studio_users` |
| Execution role | Permissions *inside* Studio / Canvas (domain default, or persona if pre-created) |

Permission sets for AWS Console access to the account are **out of scope** and optional; they are distinct from SageMaker execution roles.

### Two doors (SSO + VpcOnly)

| Door | Question | Behavior |
|------|----------|----------|
| **UI entry** | Who can *open* Studio? | Access portal / IdP — **no** native VPC/IP Launch restrict |
| **Apps / compute** | Where do JupyterLab / Canvas *run*? | Your VPC (PrivateLink, no NAT) |

SSO + VpcOnly isolates **apps/data**; it does not lock UI entry to a corporate network.

## Personas

| Persona | Execution role |
|---------|----------------|
| Default (domain) | `SageMaker-Exec-Domain` |
| ML Engineer | `SageMaker-Exec-MLEngineer` + Canvas managed policies |
| ML Admin | `SageMaker-Exec-MLAdmin` (FullAccess + Canvas AIServices) |

Domain access uses `**idc_group_names**` only. Optional `studio_users` pre-creates a profile with a persona exec role + SG (otherwise first login gets the domain default role — update later in Console/CLI if needed).

## Architecture

![Architecture](diagrams/architecture.png)

### Layers

| Layer | Role |
|-------|------|
| IdC group (existing) | Looked up by display name; assigned to domain SSO app |
| IdC user (existing) | Access portal login |
| User profile | Auto on first login, or optional TF `studio_users` (persona exec role + SG) |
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
- [Add groups and users to a domain](https://docs.aws.amazon.com/sagemaker/latest/dg/domain-groups-add.html)

## Deliverables

- Terraform (network, SGs, VPCEs, KMS, S3, execution roles, domain SSO, IdC assignments, profiles)
- Policy templates (`policies/`)
- Architecture diagram (`diagrams/architecture.png`)
- Outputs: `domain_id`, `sso_application_arn`, `studio_users`, post-apply checklist

## Expected outcomes

- Domain `VpcOnly` · Canvas + Bedrock role · `AuthMode=SSO`
- IdC groups assigned to the domain app; group members can open Studio
- Optional pre-created profiles with persona roles via `studio_users`
- Canvas FM fine-tune remains **out of scope** for VPC-only (see Limitations)

## Deployment

Backend: [S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3) — `use_lockfile = true` (native S3 locking; **no** DynamoDB table).

### Prerequisites

- Terraform **>= 1.10**
- Admin AWS credentials (`iam:PassRole` to SageMaker roles; create VPC/KMS/S3/IAM roles/SageMaker)
- Single domain Region (e.g. `us-west-2`)
- S3 **state** bucket (versioning **on**, recommended) with permissions on the state object **and** `*.tflock`
- Organizations + organization Identity Center instance; groups in `idc_group_names` already exist

### Configuration

```bash
cp terraform.tfvars.example terraform.tfvars
# Set idc_group_names (required); studio_users optional…

cp backend.hcl.example backend.hcl
# bucket / key / region for state
```

Example:

```hcl
idc_region = "us-east-1"  # if IdC home region ≠ aws_region

idc_group_names = ["Acme-SageMaker-Users", "Acme-ML-Admins"]

# Optional: pre-create profiles with persona exec roles (else first login = domain default)
# studio_users = {
#   bob = { persona = "mlengineer", sso_username = "bob@acme.com" }
# }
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

#### Access portal

1. Create an IdC user and **add them to an assigned IdC group** (required — otherwise 0 apps in the portal).
2. Open the **AWS access portal** → SageMaker domain app tile.
3. Opening Studio the first time creates the user profile (domain default role), unless you pre-created one via `studio_users`.

#### Bedrock model access

Commercial Regions: no classic “Model access” page — see [Request access to models](https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html).

1. Admin identity: `aws-marketplace:Subscribe` / `ViewSubscriptions` / `Unsubscribe` for first-time enablement.
2. Bedrock → Model catalog → playground (first invoke).
3. Anthropic (< Opus 4.7): FTU form if required.
4. Smoke-test Canvas Ready-to-use via the `bedrock-runtime` VPC endpoint.

**Fine-tuning** foundation models from Canvas in VPC-only: **not supported** (no customization VPC endpoints).

### Add / remove a user

1. **Access:** create IdC user → add to an assigned group (no Terraform required).
2. **Optional persona profile:** add `studio_users` entry → `terraform apply` (or update exec role after first login).
3. **Offboard:** remove from IdC group; if a TF profile exists, remove map entry → apply (stop apps first).

### Tear-down

```bash
# Stop Canvas / JupyterLab apps in the Console first
terraform destroy
```

Interface endpoints are billed while they exist — destroy removes them.

### Migration note

If a previous revision of this stack deployed a domain with a different auth mode, the next apply **recreates** the domain as SSO. Stop Studio/Canvas apps first.

This directory was previously named `sagemaker-domain-landing-iam`. Remote state is unchanged if `backend.hcl` `key` stays the same.

## Limitations (production)

### SSO UI entry vs apps

SSO + VpcOnly isolates **apps/data** in your VPC; it does **not** lock the **UI entry** door to a corporate network.

### Canvas fine-tune in VPC-only

Amazon Bedrock does **not** expose VPC endpoints for model customization APIs. Fine-tuning foundation models from Canvas **without internet** is unsupported ([canvas-vpc](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)).

Invoke / Ready-to-use via `bedrock-runtime` works with PrivateLink.

### IdC directory

Identity Center users and groups are **not** created by Terraform (IdP ownership).

### Bedrock model access

Marketplace subscription / Anthropic FTU is outside Terraform (account / org).

### Cost

Interface endpoints are billed per hour × AZ while they exist. Stop spaces/apps when idle.

## Out of scope (Terraform)

- Creating / syncing Identity Center users and groups
- IdC permission sets for AWS Console access
- Bedrock model access / Marketplace (manual — see Post-apply)
