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
    persona = string
  }))
  description = <<-EOT
    Map of IAM username → persona. Key = IAM user name = Studio profile name = studiouserid tag.
    persona must be "mlengineer" or "mladmin". Add/remove entries and apply to onboard/offboard.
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
