# Limitations (production)

## Profile list visibility

SageMaker `List*` APIs (**including `ListUserProfiles`**) do **not** support IAM resource-level / tag filters ([permissions reference](https://docs.aws.amazon.com/sagemaker/latest/dg/api-permissions-reference.html)).

Result: a user with the Launch policy can **see** every profile in the domain in the Console, but can only **open** their own (`CreatePresignedDomainUrl` + `studiouserid`).

Exposure is metadata (names), not kernels / the wrong execution role — if the cross-Launch deny test passes.

## Canvas fine-tune in VPC-only

Amazon Bedrock does **not** expose VPC endpoints for model customization APIs. Fine-tuning foundation models from Canvas **without internet** is unsupported ([canvas-vpc](https://docs.aws.amazon.com/sagemaker/latest/dg/canvas-vpc.html)).

Invoke / Ready-to-use via `bedrock-runtime` works with PrivateLink.

## IAM passwords

Not managed by Terraform (avoids secrets in state). Set via Console/CLI after apply.

## Bedrock model access

Marketplace subscription / Anthropic FTU is outside Terraform (account / org).

## Cost

Interface endpoints are billed per hour × AZ while they exist. Stop spaces/apps when idle.
