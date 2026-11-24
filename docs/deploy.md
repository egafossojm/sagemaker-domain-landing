# Déploiement Terraform

Réf. backend : [S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3) — `use_lockfile = true` (locking natif S3 ; **pas** de table DynamoDB).

## Prérequis

- Terraform **>= 1.10**
- AWS credentials admin (`iam:PassRole` vers les rôles SageMaker, création VPC/KMS/S3/IAM/SageMaker)
- Région unique (ex. `us-west-2`)
- Bucket S3 de **state** (versioning **on**, recommandé) + droits sur l’objet state **et** `*.tflock`

## 1. Configuration

```bash
cp terraform.tfvars.example terraform.tfvars
# Éditer studio_users, region, name_prefix…

cp backend.hcl.example backend.hcl
# bucket / key / region du state
```

Smoke **sans** remote state :

```bash
terraform init -backend=false
```

Prod :

```bash
terraform init -backend-config=backend.hcl
```

## 2. Plan / Apply

```bash
terraform plan -out=tfplan
terraform apply tfplan
```

Durée typique : plusieurs minutes (endpoints d’interface + domain `InService`).

## 3. Post-apply (manuel)

### Mots de passe Console

Les users IAM sont créés **sans** `login_profile`. Pour chaque clé de `studio_users` :

```bash
aws iam create-login-profile \
  --user-name mlengineer \
  --password 'CHANGE_ME' \
  --password-reset-required
```

Active MFA selon ta politique compte.

### Bedrock model access

Régions commerciales : pas de page « Model access » classique — voir [Request access to models](https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html).

1. Identity admin : `aws-marketplace:Subscribe` / `ViewSubscriptions` / `Unsubscribe` pour le 1er enable.
2. Bedrock → Model catalog → playground (1er invoke).
3. Anthropic (&lt; Opus 4.7) : FTU form si requis.
4. Smoke Canvas RTU via VPCE `bedrock-runtime`.

**Fine-tune** FM depuis Canvas en VPC-only : **non supporté** (pas de VPCE customization).

### Test binding Launch

1. Login `mlengineer` → Launch profil `mlengineer` OK.
2. Launch `mladmin` → AccessDenied sur `CreatePresignedDomainUrl`.
3. Symétrique pour `mladmin`.

## 4. Ajouter / retirer un user

Éditer `studio_users` dans `terraform.tfvars` :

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

Pour **supprimer** : retire l’entrée → apply (détruit profil Studio puis user IAM). Stoppe les apps/spaces du profil avant si besoin.

## 5. Tear-down

```bash
# Stop Canvas / JupyterLab apps in Console first
terraform destroy
```

Les endpoints d’interface sont facturés tant qu’ils existent — destroy les retire.
