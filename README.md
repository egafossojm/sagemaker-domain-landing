# SageMaker Domain Landing IAM

**Offre Work** — Landing zone Amazon SageMaker AI (Studio + Canvas) en **VPC only**, auth **IAM**, chiffrement **CMK**, personas ML, binding Launch `studiouserid`.

Infrastructure-as-Code : **Terraform** · state S3 + `use_lockfile` ([doc backend S3](https://developer.hashicorp.com/terraform/language/backend/s3)).

## Problème

Quick setup / Unified Studio : Internet managé, un gros rôle, admin ouvre tous les profils. Canvas non contrôlé en VPC. Onboarding users fragile.

## Solution

| Capacité | Détail |
|----------|--------|
| Réseau | VPC privé, **0 NAT/IGW**, endpoints PrivateLink (core Canvas + `bedrock-runtime`) |
| Domain | Auth IAM · `VpcOnly` · CMK · JupyterLab idle 60 · Canvas storage custom S3 |
| Personas | Exec Domain / MLAdmin / MLEngineer + rôle Bedrock Canvas |
| Accès | Groupes IAM + policy Launch ; profils tagués `studiouserid` |
| Flexibilité | `studio_users` map → add/remove user = `terraform apply` |

Voir [docs/architecture.md](docs/architecture.md) et [diagrams/architecture.png](diagrams/architecture.png).

## Personas

| Persona | IAM group | Execution role |
|---------|-----------|----------------|
| Default (domain) | — | `SageMaker-Exec-Domain` |
| ML Engineer | `sm-ml-engineers` | `SageMaker-Exec-MLEngineer` + Canvas managed policies |
| ML Admin | `sm-ml-admins` | `SageMaker-Exec-MLAdmin` (FullAccess + Canvas AIServices) |

## Déploiement

→ **[docs/deploy.md](docs/deploy.md)** (init backend S3, plan, apply, post-apply).

```bash
cp terraform.tfvars.example terraform.tfvars
cp backend.hcl.example backend.hcl   # renseigner bucket state
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

## Livrables

- Terraform (réseau, SG, VPCE, KMS, S3, IAM, domain, users/profils)
- Policies templates (`policies/`)
- Architecture PNG + docs déploiement / limites
- Outputs : `domain_id`, `studio_users`, checklist post-apply

## Résultats attendus

- Domain `VpcOnly` · Canvas + Bedrock role
- Deny cross-Launch (ouvrir le profil d’un autre user → AccessDenied)
- Onboarding : éditer `studio_users` puis apply
- Fine-tune FM Canvas **hors** VPC-only ([limitations](docs/limitations.md))

## Hors scope Terraform

- Mots de passe Console IAM (set après apply)
- Accès modèles Bedrock / Marketplace (manuel — voir deploy)
