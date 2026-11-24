resource "aws_security_group" "vpce" {
  name        = "sm-${replace(var.name_prefix, "ai-", "")}-vpce"
  description = "VPC endpoints (HTTPS from domain + persona SGs)"
  vpc_id      = aws_vpc.this.id

  tags = { Name = "sm-${replace(var.name_prefix, "ai-", "")}-vpce" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "domain" {
  name        = "sm-${replace(var.name_prefix, "ai-", "")}-domain"
  description = "SageMaker domain / shared spaces"
  vpc_id      = aws_vpc.this.id

  tags = { Name = "sm-${replace(var.name_prefix, "ai-", "")}-domain" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "user_mlengineer" {
  name        = "sm-${replace(var.name_prefix, "ai-", "")}-user-mlengineer"
  description = "MLEngineer private spaces"
  vpc_id      = aws_vpc.this.id

  tags = { Name = "sm-${replace(var.name_prefix, "ai-", "")}-user-mlengineer" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "user_mladmin" {
  name        = "sm-${replace(var.name_prefix, "ai-", "")}-user-mladmin"
  description = "MLAdmin private spaces"
  vpc_id      = aws_vpc.this.id

  tags = { Name = "sm-${replace(var.name_prefix, "ai-", "")}-user-mladmin" }

  lifecycle {
    create_before_destroy = true
  }
}

# --- VPCE inbound 443 from domain + personas ---
resource "aws_vpc_security_group_ingress_rule" "vpce_from_domain" {
  security_group_id            = aws_security_group.vpce.id
  referenced_security_group_id = aws_security_group.domain.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_security_group_ingress_rule" "vpce_from_mlengineer" {
  security_group_id            = aws_security_group.vpce.id
  referenced_security_group_id = aws_security_group.user_mlengineer.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

resource "aws_vpc_security_group_ingress_rule" "vpce_from_mladmin" {
  security_group_id            = aws_security_group.vpce.id
  referenced_security_group_id = aws_security_group.user_mladmin.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

# --- Self NFS 2049 + ephemeral for domain & personas ---
locals {
  studio_sgs = {
    domain     = aws_security_group.domain.id
    mlengineer = aws_security_group.user_mlengineer.id
    mladmin    = aws_security_group.user_mladmin.id
  }
}

resource "aws_vpc_security_group_ingress_rule" "studio_nfs_self" {
  for_each = local.studio_sgs

  security_group_id            = each.value
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
}

resource "aws_vpc_security_group_egress_rule" "studio_nfs_self" {
  for_each = local.studio_sgs

  security_group_id            = each.value
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
}

resource "aws_vpc_security_group_ingress_rule" "studio_ephemeral_self" {
  for_each = local.studio_sgs

  security_group_id            = each.value
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = 8192
  to_port                      = 65535
}

resource "aws_vpc_security_group_egress_rule" "studio_ephemeral_self" {
  for_each = local.studio_sgs

  security_group_id            = each.value
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = 8192
  to_port                      = 65535
}

resource "aws_vpc_security_group_egress_rule" "studio_to_vpce" {
  for_each = local.studio_sgs

  security_group_id            = each.value
  referenced_security_group_id = aws_security_group.vpce.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}
