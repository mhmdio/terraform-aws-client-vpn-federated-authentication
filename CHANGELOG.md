# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.0.0] - 11-12-2026

### Breaking

- require Terraform/OpenTofu `>= 1.3`, `hashicorp/aws >= 6.11` and `hashicorp/tls >= 4.0`
- fix `vpn_endpoint_security_groups` output, which read the `security_groups` attribute of network associations that AWS provider v5 removed
- security group is created with `count` (`create_security_group`); a `moved` block migrates existing state
- `client_cidr_block` is optional (required unless traffic is IPv6-only)

### Added

- `session_timeout_hours` and `disconnect_on_session_timeout`
- `client_login_banner_text`
- `client_connect_lambda_function_arn` (client connect handler)
- `client_route_enforcement_enabled`
- `endpoint_ip_address_type` and `traffic_ip_address_type` (IPv6 / dual-stack)
- `self_service_saml_provider_arn`, required to enable the self-service portal with federated authentication
- `create_security_group`
- `cloudwatch_log_group_kms_key_id`
- `certificate_validity_period_hours`
- outputs: `vpn_self_service_portal_url`, `vpn_network_association_ids`, `saml_provider_arn`, `server_certificate_arn`, `ca_certificate_pem`, `cloudwatch_log_group_name`
- input validation for `self_service_portal`, `transport_protocol`, `vpn_port`, `session_timeout_hours`, IP address types and `authorization_rules`, plus preconditions for the SAML provider and self-service portal
- `terraform test` unit tests with mocked providers
- CI workflow running `fmt`, `validate` and `test` on Terraform and OpenTofu

### Changed

- `authorization_rules`: `access_group_id`, `authorize_all_groups` and `description` are optional, and the list defaults to `[]`; `authorize_all_groups = false` is sent as null
- `additional_routes`: `description` is optional and falls back to `var.description` (the old fallback never applied)
- routes depend on the subnet associations, which fixes a race on first apply
- ACM certificates are tagged and use `create_before_destroy`
- `cloudwatch_log_retention_days` accepts the newer CloudWatch retention values (1096, 2192, 2557, 2922, 3288)
- complete, runnable `examples/basic`
- replace the deprecated tfsec action with Trivy and update GitHub Actions versions
- infracost: price `examples/basic` and skip when `INFRACOST_API_KEY` is unavailable (fork PRs)

## [2.0.2] - 20-10-2022

- add `vpc_id` to client vpn endpoint to access security group
- update vpn route to have description & subnet name as id to avoid duplicate error

## [2.0.1] - 19-10-2022

- fix `for_each` issue for list(objects) for authorization_rules & additional_routes

## [2.0.0] - 27-09-2022

- update TLS provider to latest
- update aws provider to v4
- fix deprecations
- fix upgrading arguments
- fix pipelines

## [1.1.1] - 16-06-2021

- fix to map

## [1.1.0] - 16-06-2021

- update `map` to `tomap`

## [1.0.1] - 16-06-2021

- update README.md

## [1.0.0] - 16-06-2021

- update Terraform version to v1.0.0
- update terraform-aws-provider to v3.45
- add changelog
- add CODEOWNERS
- update gitignore
