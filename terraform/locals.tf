locals {
  effective_ssh_cidr_blocks = var.ssh_cidr_blocks != null ? var.ssh_cidr_blocks : var.trusted_cidr_blocks

  effective_extra_ingress_rules = [
    for rule in var.extra_ingress_rules : {
      description = rule.description
      from_port   = rule.from_port
      to_port     = rule.to_port
      protocol    = rule.protocol
      cidr_blocks = rule.cidr_blocks != null ? rule.cidr_blocks : var.trusted_cidr_blocks
    }
  ]
}
