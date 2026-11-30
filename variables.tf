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

variable "auth_mode" {
  type        = string
  description = <<-EOT
    SageMaker domain auth mode: IAM (Console users + studiouserid Launch) or SSO (IAM Identity Center).
    Changing IAM ↔ SSO replaces the domain (destroy/recreate).
  EOT
  default     = "IAM"

  validation {
    condition     = contains(["IAM", "SSO"], var.auth_mode)
    error_message = "auth_mode must be IAM or SSO."
  }
}

variable "idc_region" {
  type        = string
  description = "Region of the IAM Identity Center organization instance (may differ from aws_region). Used only when auth_mode=SSO."
  default     = null
}

variable "idc_group_names" {
  type        = set(string)
  description = <<-EOT
    Display names of existing Identity Center groups to assign to the SageMaker domain app (SSO mode only).
    Client-specific names are fine (e.g. Acme-SageMaker-Users). Groups are looked up, not created.
    Decoupled from studio_users personas (persona only selects exec role + SG).
  EOT
  default     = ["sm-ml-engineers", "sm-ml-admins"]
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
    sso_username = optional(string)
  }))
  description = <<-EOT
    Map of Studio users. Key = Studio user profile name.
    IAM mode: key = IAM username = studiouserid; do not set sso_username.
    SSO mode: set sso_username to the IdC UserName (e.g. email); domain access via idc_group_names.
    persona must be mlengineer or mladmin (exec role + SG only).
  EOT
  default = {
    mlengineer = { persona = "mlengineer" }
    mladmin    = { persona = "mladmin" }
  }

  validation {
    condition = alltrue([
      for u, cfg in var.studio_users : contains(["mlengineer", "mladmin"], cfg.persona)
    ])
    error_message = "Each studio_users.*.persona must be mlengineer or mladmin."
  }
}

variable "tags" {
  type        = map(string)
  description = "Additional tags merged into provider default_tags."
  default = {
    Environment = "lab"
  }
}

check "studio_users_match_auth_mode" {
  assert {
    condition = var.auth_mode != "IAM" || alltrue([
      for _, cfg in var.studio_users : cfg.sso_username == null
    ])
    error_message = "When auth_mode=IAM, do not set studio_users.*.sso_username."
  }

  assert {
    condition = var.auth_mode != "SSO" || alltrue([
      for _, cfg in var.studio_users :
      try(cfg.sso_username, null) != null && length(cfg.sso_username) > 0
    ])
    error_message = "When auth_mode=SSO, every studio_users entry needs a non-empty sso_username (IdC UserName)."
  }

  assert {
    condition     = var.auth_mode != "SSO" || length(var.idc_group_names) > 0
    error_message = "When auth_mode=SSO, idc_group_names must list at least one existing IdC group display name."
  }
}
