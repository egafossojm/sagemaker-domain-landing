variable "aws_region" {
  type        = string
  description = "AWS Region for the SageMaker domain (single-region landing zone)."
  default     = "us-west-2"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for resource names (VPC, domain, bucket alias, etc.)."
  default     = "ai-lab00"
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR (private-only; no IGW/NAT)."
  default     = "10.80.0.0/16"
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "Two private subnet CIDRs in distinct AZs."
  default     = ["10.80.1.0/24", "10.80.2.0/24"]
}

variable "domain_name" {
  type        = string
  description = "SageMaker domain name."
  default     = "ai-lab00-domain"
}

variable "idc_region" {
  type        = string
  description = "Region of the IAM Identity Center organization instance (may differ from aws_region)."
  default     = null
}

variable "idc_group_names" {
  type        = set(string)
  description = <<-EOT
    Display names of existing Identity Center groups to assign to the SageMaker domain app.
    Client-specific names are fine (e.g. Acme-SageMaker-Users). Groups are looked up, not created.
  EOT
  default     = ["sm-ml-engineers", "sm-ml-admins"]

  validation {
    condition     = length(var.idc_group_names) > 0
    error_message = "idc_group_names must list at least one existing IdC group display name."
  }
}

variable "jupyter_idle_minutes" {
  type        = number
  description = "JupyterLab idle shutdown (minutes). Min 60 per AWS."
  default     = 60

  validation {
    condition     = var.jupyter_idle_minutes >= 60 && var.jupyter_idle_minutes <= 525600
    error_message = "jupyter_idle_minutes must be between 60 and 525600."
  }
}

variable "default_ebs_size_gb" {
  type        = number
  description = "Default space EBS size (GiB)."
  default     = 16
}

variable "max_ebs_size_gb" {
  type        = number
  description = "Max space EBS size (GiB)."
  default     = 32
}

variable "studio_users" {
  type = map(object({
    persona      = string
    sso_username = string
  }))
  description = <<-EOT
    Optional. Pre-create Studio profiles with a persona exec role + SG.
    Access requires IdC group membership (idc_group_names), not this map.
    Without studio_users, the profile is created on first successful Studio open (domain default role).
    Key = profile name; sso_username = IdC UserName; persona = mlengineer or mladmin.
  EOT
  default     = {}

  validation {
    condition = alltrue([
      for u, cfg in var.studio_users : contains(["mlengineer", "mladmin"], cfg.persona)
    ])
    error_message = "Each studio_users.*.persona must be mlengineer or mladmin."
  }

  validation {
    condition = alltrue([
      for _, cfg in var.studio_users : length(cfg.sso_username) > 0
    ])
    error_message = "Each studio_users.*.sso_username must be a non-empty IdC UserName."
  }
}

variable "tags" {
  type        = map(string)
  description = "Additional tags merged into provider default_tags."
  default = {
    Environment = "lab"
  }
}
