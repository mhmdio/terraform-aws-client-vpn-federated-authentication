provider "aws" {
  region = local.region
}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name   = "example"
  region = "eu-west-1"

  vpc_cidr = "10.0.0.0/16"
  azs      = slice(data.aws_availability_zones.available.names, 0, 2)

  tags = {
    Example = local.name
  }
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = local.name
  cidr = local.vpc_cidr

  azs             = local.azs
  private_subnets = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 4, k)]

  tags = local.tags
}

module "client_vpn" {
  source = "../../"

  name        = "${local.name}-vpn"
  description = "${local.name}-vpn"
  domain_name = "example.com"
  tags        = local.tags

  # Export the metadata document from your identity provider's AWS Client VPN app.
  saml_metadata_document = fileexists("${path.module}/saml-metadata.xml") ? file("${path.module}/saml-metadata.xml") : null
  saml_provider_arn      = fileexists("${path.module}/saml-metadata.xml") ? null : var.saml_provider_arn

  vpc_id             = module.vpc.vpc_id
  associated_subnets = module.vpc.private_subnets
  client_cidr_block  = "10.100.0.0/22"

  # AmazonProvidedDNS is the VPC base address + 2.
  dns_servers = [cidrhost(local.vpc_cidr, 2)]

  session_timeout_hours            = 12
  client_route_enforcement_enabled = true
  client_login_banner_text         = "Authorised use only."

  authorization_rules = [
    {
      name                 = "all-users-dns"
      description          = "Every user can reach the VPC resolver"
      authorize_all_groups = true
      target_network_cidr  = "${cidrhost(local.vpc_cidr, 2)}/32"
    },
    {
      name                = "admins-vpc"
      description         = "Admins can reach the whole VPC"
      access_group_id     = var.admin_group_id
      target_network_cidr = local.vpc_cidr
    },
  ]
}
