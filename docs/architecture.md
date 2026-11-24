# Architecture

![Architecture](../diagrams/architecture.png)

## Flux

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

## Couches

| Couche | Rôle |
|--------|------|
| IAM group | Porte `SageMakerStudioLaunchOwnProfile` |
| IAM user | Login Console ; `${aws:username}` |
| User profile | Tag `studiouserid` + exec role + SG persona |
| VPC | Private only · PrivateLink · private DNS |
| CMK | Volumes domain + bucket artifacts |

## Endpoints interface (extraits)

- `com.amazonaws.<region>.sagemaker.api` / `runtime`
- `aws.sagemaker.<region>.notebook` · `aws.sagemaker.<region>.studio`
- `com.amazonaws.<region>.bedrock-runtime`
- STS, Logs, Monitoring, ECR, EC2, AAS, KMS, Data Science Assistant

Gateway S3 : policy Canvas **basic + GenAI** (`jumpstart-cache-prod`, `fmeval`).

## Références AWS

- [Configure Canvas in a VPC without internet](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)
- [AWS services PrivateLink](https://docs.aws.amazon.com/vpc/latest/privatelink/aws-services-privatelink-support.html)
- [Notebook interface endpoint](https://docs.aws.amazon.com/sagemaker/latest/dg/notebook-interface-endpoint.html) (`aws.sagemaker.region.notebook`)
