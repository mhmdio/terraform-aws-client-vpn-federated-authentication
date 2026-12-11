locals {
  saml_provider_arn = try(aws_iam_saml_provider.this[0].arn, var.saml_provider_arn)

  security_group_ids = concat(
    var.create_security_group ? [aws_security_group.this[0].id] : [],
    var.additional_security_groups
  )
}

################################################################################
# Certificates
################################################################################

resource "tls_private_key" "ca" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "ca" {
  private_key_pem = tls_private_key.ca.private_key_pem

  subject {
    common_name  = "ca.vpn.${var.domain_name}"
    organization = var.name
  }

  validity_period_hours = var.certificate_validity_period_hours
  is_ca_certificate     = true

  allowed_uses = [
    "cert_signing",
    "crl_signing",
  ]
}

resource "aws_acm_certificate" "ca" {
  private_key      = tls_private_key.ca.private_key_pem
  certificate_body = tls_self_signed_cert.ca.cert_pem

  tags = merge(var.tags, { Name = "${var.name}-ca" })

  lifecycle {
    create_before_destroy = true
  }
}

resource "tls_private_key" "server" {
  algorithm = "RSA"
}

resource "tls_cert_request" "server" {
  private_key_pem = tls_private_key.server.private_key_pem

  subject {
    common_name  = "server.vpn.${var.domain_name}"
    organization = var.name
  }
}

resource "tls_locally_signed_cert" "server" {
  cert_request_pem      = tls_cert_request.server.cert_request_pem
  ca_private_key_pem    = tls_private_key.ca.private_key_pem
  ca_cert_pem           = tls_self_signed_cert.ca.cert_pem
  validity_period_hours = var.certificate_validity_period_hours

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]
}

resource "aws_acm_certificate" "server" {
  private_key       = tls_private_key.server.private_key_pem
  certificate_body  = tls_locally_signed_cert.server.cert_pem
  certificate_chain = tls_self_signed_cert.ca.cert_pem

  tags = merge(var.tags, { Name = "${var.name}-server" })

  lifecycle {
    create_before_destroy = true
  }
}

################################################################################
# Logging
################################################################################

resource "aws_cloudwatch_log_group" "this" {
  name              = var.name
  retention_in_days = var.cloudwatch_log_retention_days
  kms_key_id        = var.cloudwatch_log_group_kms_key_id
  tags              = var.tags
}

resource "aws_cloudwatch_log_stream" "this" {
  name           = var.name
  log_group_name = aws_cloudwatch_log_group.this.name
}

################################################################################
# SAML provider
################################################################################

resource "aws_iam_saml_provider" "this" {
  count                  = var.saml_metadata_document != null ? 1 : 0
  name                   = var.name
  tags                   = var.tags
  saml_metadata_document = var.saml_metadata_document
}

################################################################################
# Client VPN endpoint
################################################################################

resource "aws_ec2_client_vpn_endpoint" "this" {
  description                   = var.description
  client_cidr_block             = var.client_cidr_block
  server_certificate_arn        = aws_acm_certificate.server.arn
  split_tunnel                  = var.split_tunnel_enabled
  self_service_portal           = var.self_service_portal
  session_timeout_hours         = var.session_timeout_hours
  disconnect_on_session_timeout = var.disconnect_on_session_timeout
  dns_servers                   = length(var.dns_servers) > 0 ? var.dns_servers : null
  transport_protocol            = var.transport_protocol
  vpn_port                      = var.vpn_port
  vpc_id                        = var.vpc_id
  endpoint_ip_address_type      = var.endpoint_ip_address_type
  traffic_ip_address_type       = var.traffic_ip_address_type
  security_group_ids            = local.security_group_ids

  tags = merge(var.tags, { Name = var.name })

  authentication_options {
    type                           = "federated-authentication"
    saml_provider_arn              = local.saml_provider_arn
    self_service_saml_provider_arn = var.self_service_saml_provider_arn
  }

  connection_log_options {
    enabled               = true
    cloudwatch_log_group  = aws_cloudwatch_log_group.this.name
    cloudwatch_log_stream = aws_cloudwatch_log_stream.this.name
  }

  client_login_banner_options {
    enabled     = var.client_login_banner_text != null
    banner_text = var.client_login_banner_text
  }

  client_connect_options {
    enabled             = var.client_connect_lambda_function_arn != null
    lambda_function_arn = var.client_connect_lambda_function_arn
  }

  dynamic "client_route_enforcement_options" {
    for_each = var.client_route_enforcement_enabled != null ? [var.client_route_enforcement_enabled] : []

    content {
      enforced = client_route_enforcement_options.value
    }
  }

  lifecycle {
    precondition {
      condition     = local.saml_provider_arn != null
      error_message = "Either `saml_metadata_document` or `saml_provider_arn` must be set."
    }

    precondition {
      condition     = var.self_service_portal == "disabled" || var.self_service_saml_provider_arn != null
      error_message = "`self_service_saml_provider_arn` must be set when `self_service_portal` is \"enabled\"."
    }

    precondition {
      condition     = var.traffic_ip_address_type == "ipv6" || var.client_cidr_block != null
      error_message = "`client_cidr_block` is required unless `traffic_ip_address_type` is \"ipv6\"."
    }
  }
}

resource "aws_security_group" "this" {
  count = var.create_security_group ? 1 : 0

  name_prefix = var.name
  description = var.description
  tags        = var.tags
  vpc_id      = var.vpc_id

  ingress {
    description = var.description
    from_port   = 0
    protocol    = -1
    self        = true
    to_port     = 0
  }

  egress {
    description = var.description
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# v2.x managed the security group without `count`.
moved {
  from = aws_security_group.this
  to   = aws_security_group.this[0]
}

resource "aws_ec2_client_vpn_network_association" "this" {
  for_each               = toset(var.associated_subnets)
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  subnet_id              = each.value
}

resource "aws_ec2_client_vpn_authorization_rule" "rules" {
  for_each               = { for rule in var.authorization_rules : rule.name => rule }
  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  target_network_cidr    = each.value.target_network_cidr
  description            = coalesce(each.value.description, var.description)
  access_group_id        = each.value.access_group_id
  # Must be null (not false) when access_group_id is set: the provider treats
  # any non-null value as "set" and rejects it alongside access_group_id.
  authorize_all_groups = each.value.authorize_all_groups == true ? true : null
}

resource "aws_ec2_client_vpn_route" "additional" {
  for_each = {
    for route in var.additional_routes :
    "${coalesce(route.description, route.destination_cidr_block)} + ${route.target_vpc_subnet_id}" => route
  }

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  description            = coalesce(each.value.description, var.description)
  destination_cidr_block = each.value.destination_cidr_block
  target_vpc_subnet_id   = each.value.target_vpc_subnet_id

  # Routes can only target subnets that are associated with the endpoint.
  depends_on = [aws_ec2_client_vpn_network_association.this]
}
