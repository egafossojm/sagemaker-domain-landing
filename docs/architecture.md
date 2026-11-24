# Architecture

![Architecture](../diagrams/architecture.png)

## Flow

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

## Layers

| Layer | Role |
|-------|------|
| IAM group | Holds `SageMakerStudioLaunchOwnProfile` |
| IAM user | Console login; `${aws:username}` |
| User profile | `studiouserid` tag + exec role + persona SG |
| VPC | Private only · PrivateLink · private DNS |
| CMK | Domain volumes + artifact bucket |

## Interface endpoints (selected)

- `com.amazonaws.<region>.sagemaker.api` / `runtime`
- `aws.sagemaker.<region>.notebook` · `aws.sagemaker.<region>.studio`
- `com.amazonaws.<region>.bedrock-runtime`
- STS, Logs, Monitoring, ECR, EC2, Application Auto Scaling, KMS, Data Science Assistant

S3 gateway: Canvas **basic + GenAI** policy (`jumpstart-cache-prod`, `fmeval`).

## AWS references

- [Configure Canvas in a VPC without internet](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)
- [AWS services PrivateLink](https://docs.aws.amazon.com/vpc/latest/privatelink/aws-services-privatelink-support.html)
- [Notebook interface endpoint](https://docs.aws.amazon.com/sagemaker/latest/dg/notebook-interface-endpoint.html) (`aws.sagemaker.region.notebook`)
