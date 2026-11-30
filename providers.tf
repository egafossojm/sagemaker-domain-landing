provider "aws" {
  region = var.aws_region

  default_tags {
    tags = merge(var.tags, {
      Project   = var.name_prefix
      ManagedBy = "terraform"
    })
  }
}

# Identity Center / Identity Store APIs (org instance region; may differ from domain region).
provider "aws" {
  alias  = "idc"
  region = coalesce(var.idc_region, var.aws_region)

  default_tags {
    tags = merge(var.tags, {
      Project   = var.name_prefix
      ManagedBy = "terraform"
    })
  }
}
