# Limitations (production)

## Liste des profils visible

Les APIs `List*` SageMaker (**dont `ListUserProfiles`**) ne supportent **pas** de filtre IAM resource-level / tag ([réf. permissions](https://docs.aws.amazon.com/sagemaker/latest/dg/api-permissions-reference.html)).

Conséquence : un user avec la policy Launch **voit** tous les profils du domain dans la Console, mais ne peut **ouvrir** que le sien (`CreatePresignedDomainUrl` + `studiouserid`).

Fuite = métadonnées (noms), pas accès kernels / mauvais execution role — si le test cross-Launch est vert.

## Fine-tune Canvas en VPC-only

Amazon Bedrock **n’expose pas** de VPC endpoint pour les APIs de customization. Fine-tune de fondation models depuis Canvas **sans Internet** = non supporté ([canvas-vpc](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)).

Invoke / Ready-to-use via `bedrock-runtime` = OK avec PrivateLink.

## Mots de passe IAM

Non gérés par Terraform (évite secrets dans le state). Set Console/CLI après apply.

## Model access Bedrock

Abonnement Marketplace / FTU Anthropic = hors Terraform (compte / org).

## Coût

Endpoints d’interface facturés à l’heure × AZ tant qu’ils existent. Stoppe spaces/apps hors usage.
