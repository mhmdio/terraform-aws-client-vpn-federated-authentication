# Unit tests with mocked providers: `terraform test` (Terraform >= 1.7).

mock_provider "aws" {
  mock_resource "aws_iam_saml_provider" {
    defaults = {
      arn = "arn:aws:iam::123456789012:saml-provider/test"
    }
  }

  mock_resource "aws_acm_certificate" {
    defaults = {
      arn = "arn:aws:acm:eu-west-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
    }
  }

  mock_resource "aws_security_group" {
    defaults = {
      id = "sg-0123456789abcdef0"
    }
  }
}

mock_provider "tls" {}

variables {
  name                   = "test-vpn"
  description            = "test-vpn"
  domain_name            = "example.com"
  vpc_id                 = "vpc-0123456789abcdef0"
  client_cidr_block      = "10.100.0.0/22"
  associated_subnets     = ["subnet-a", "subnet-b"]
  saml_metadata_document = "<EntityDescriptor>${join("", [for i in range(100) : "<!-- padding -->"])}</EntityDescriptor>"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_ec2_client_vpn_endpoint.this.session_timeout_hours == 24
    error_message = "session_timeout_hours should default to 24"
  }

  assert {
    condition     = aws_ec2_client_vpn_endpoint.this.client_login_banner_options[0].enabled == false
    error_message = "login banner should be disabled by default"
  }

  assert {
    condition     = aws_ec2_client_vpn_endpoint.this.client_connect_options[0].enabled == false
    error_message = "client connect handler should be disabled by default"
  }

  assert {
    condition     = length(aws_ec2_client_vpn_endpoint.this.client_route_enforcement_options) == 0
    error_message = "route enforcement should be left to AWS when unset"
  }

  assert {
    condition     = length(aws_security_group.this) == 1
    error_message = "security group should be created by default"
  }

  assert {
    condition     = length(aws_ec2_client_vpn_network_association.this) == 2
    error_message = "each subnet should be associated"
  }
}

run "authorization_rules_and_routes" {
  command = plan

  variables {
    authorization_rules = [
      {
        name                 = "all"
        authorize_all_groups = true
        target_network_cidr  = "10.0.0.0/16"
      },
      {
        name                 = "group"
        access_group_id      = "group-1"
        authorize_all_groups = false
        description          = "group rule"
        target_network_cidr  = "10.1.0.0/16"
      },
    ]

    additional_routes = [
      {
        destination_cidr_block = "10.1.0.0/16"
        target_vpc_subnet_id   = "subnet-a"
      },
      {
        destination_cidr_block = "10.2.0.0/16"
        description            = "peer"
        target_vpc_subnet_id   = "subnet-b"
      },
    ]
  }

  assert {
    condition     = aws_ec2_client_vpn_authorization_rule.rules["group"].authorize_all_groups == null
    error_message = "authorize_all_groups = false must be sent as null alongside access_group_id"
  }

  assert {
    condition     = aws_ec2_client_vpn_authorization_rule.rules["all"].description == "test-vpn"
    error_message = "rule description should fall back to var.description"
  }

  assert {
    condition     = aws_ec2_client_vpn_route.additional["10.1.0.0/16 + subnet-a"].description == "test-vpn"
    error_message = "route without description should be keyed by CIDR and use var.description"
  }

  assert {
    condition     = aws_ec2_client_vpn_route.additional["peer + subnet-b"].description == "peer"
    error_message = "route with description should keep the v2 key format"
  }
}

run "new_endpoint_options" {
  command = plan

  variables {
    session_timeout_hours              = 12
    disconnect_on_session_timeout      = true
    client_login_banner_text           = "Hello"
    client_route_enforcement_enabled   = true
    client_connect_lambda_function_arn = "arn:aws:lambda:eu-west-1:123456789012:function:AWSClientVPN-check"
    self_service_portal                = "enabled"
    self_service_saml_provider_arn     = "arn:aws:iam::123456789012:saml-provider/portal"
  }

  assert {
    condition     = aws_ec2_client_vpn_endpoint.this.client_login_banner_options[0].banner_text == "Hello"
    error_message = "banner text not set"
  }

  assert {
    condition     = aws_ec2_client_vpn_endpoint.this.client_route_enforcement_options[0].enforced == true
    error_message = "route enforcement not set"
  }

  assert {
    condition     = aws_ec2_client_vpn_endpoint.this.client_connect_options[0].enabled == true
    error_message = "client connect handler not enabled"
  }
}

run "existing_saml_provider_and_security_groups" {
  command = plan

  variables {
    saml_metadata_document     = null
    saml_provider_arn          = "arn:aws:iam::123456789012:saml-provider/existing"
    create_security_group      = false
    additional_security_groups = ["sg-existing"]
  }

  assert {
    condition     = length(aws_iam_saml_provider.this) == 0 && length(aws_security_group.this) == 0
    error_message = "SAML provider and security group should not be created"
  }

  assert {
    condition     = aws_ec2_client_vpn_endpoint.this.security_group_ids == toset(["sg-existing"])
    error_message = "only the supplied security group should be attached"
  }
}

run "rejects_missing_saml" {
  command = plan

  variables {
    saml_metadata_document = null
  }

  expect_failures = [aws_ec2_client_vpn_endpoint.this]
}

run "rejects_portal_without_saml_provider" {
  command = plan

  variables {
    self_service_portal = "enabled"
  }

  expect_failures = [aws_ec2_client_vpn_endpoint.this]
}

run "rejects_ambiguous_authorization_rule" {
  command = plan

  variables {
    authorization_rules = [
      {
        name                = "neither"
        target_network_cidr = "10.0.0.0/16"
      },
    ]
  }

  expect_failures = [var.authorization_rules]
}

run "rejects_bad_session_timeout" {
  command = plan

  variables {
    session_timeout_hours = 6
  }

  expect_failures = [var.session_timeout_hours]
}
