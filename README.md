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

See [docs/architecture.md](docs/architecture.md) and [diagrams/architecture.png](diagrams/architecture.png).

## Personas

| Persona | IAM group | Execution role |
|---------|-----------|----------------|
| Default (domain) | — | `SageMaker-Exec-Domain` |
| ML Engineer | `sm-ml-engineers` | `SageMaker-Exec-MLEngineer` + Canvas managed policies |
| ML Admin | `sm-ml-admins` | `SageMaker-Exec-MLAdmin` (FullAccess + Canvas AIServices) |

## Deployment

→ **[docs/deploy.md](docs/deploy.md)** (S3 backend init, plan, apply, post-apply).

```bash
cp terraform.tfvars.example terraform.tfvars
cp backend.hcl.example backend.hcl   # set state bucket
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

## Deliverables

- Terraform (network, SGs, VPCEs, KMS, S3, IAM, domain, users/profiles)
- Policy templates (`policies/`)
- Architecture PNG + deploy / limitations docs
- Outputs: `domain_id`, `studio_users`, post-apply checklist

## Expected outcomes

- Domain `VpcOnly` · Canvas + Bedrock role
- Deny cross-Launch (opening another user’s profile → AccessDenied)
- Onboarding: edit `studio_users`, then apply
- Canvas FM fine-tune remains **out of scope** for VPC-only ([limitations](docs/limitations.md))

## Out of scope (Terraform)

- IAM Console passwords (set after apply)
- Bedrock model access / Marketplace (manual — see deploy)
