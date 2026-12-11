# AWS Client VPN Deployment with federated-authentication

Terraform module for an AWS Client VPN endpoint that authenticates users with SAML federated authentication (for example Azure AD / Entra ID, Okta or Google Workspace).

It creates:

- a self-signed CA and server certificate, imported into ACM
- an IAM SAML provider (or uses an existing one)
- the Client VPN endpoint, its subnet associations, authorization rules and routes
- a security group for the endpoint (optional)
- a CloudWatch log group and stream for connection logs

## Usage

```hcl
module "client_vpn" {
  source  = "mhmdio/client-vpn-federated-authentication/aws"
  version = "~> 3.0"

  name        = "client-vpn"
  description = "Client VPN"
  domain_name = "example.com"

  saml_metadata_document = file("saml-metadata.xml")

  vpc_id             = "vpc-0123456789abcdef0"
  associated_subnets = ["subnet-aaaa", "subnet-bbbb"]
  client_cidr_block  = "10.100.0.0/22"
  dns_servers        = ["10.0.0.2"]

  session_timeout_hours            = 12
  client_route_enforcement_enabled = true

  authorization_rules = [
    {
      name                 = "everyone-vpc"
      authorize_all_groups = true
      target_network_cidr  = "10.0.0.0/16"
    },
    {
      name                = "admins-peered-vpc"
      access_group_id     = "<idp-group-id>"
      target_network_cidr = "10.1.0.0/16"
    },
  ]

  additional_routes = [
    {
      description            = "admins-peered-vpc"
      destination_cidr_block = "10.1.0.0/16"
      target_vpc_subnet_id   = "subnet-aaaa"
    },
  ]
}
```

See [examples/basic](examples/basic) for a complete example.

## Upgrading from v2.x to v3.0

v3.0 targets the current AWS provider. v2.x does not work with AWS provider v5 or later, because it read the `security_groups` attribute of `aws_ec2_client_vpn_network_association`, which provider v5 removed.

- **Provider versions.** Terraform/OpenTofu `>= 1.3`, `hashicorp/aws >= 6.11` and `hashicorp/tls >= 4.0` are now required. Upgrade the AWS provider in the calling configuration first (see the provider's [v5](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/guides/version-5-upgrade) and [v6](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/guides/version-6-upgrade) upgrade guides).
- **Security group address.** The security group is now `aws_security_group.this[0]`. A `moved` block in the module migrates the state, so nothing is replaced.
- **`authorization_rules`.** `access_group_id`, `authorize_all_groups` and `description` are now optional, and `authorization_rules` defaults to `[]`. Each rule must set exactly one of `access_group_id` or `authorize_all_groups = true`. `authorize_all_groups = false` is now sent to AWS as null, so it no longer conflicts with `access_group_id`. Existing v2 inputs keep working unchanged.
- **`additional_routes`.** `description` is now optional and defaults to `var.description`. Routes that set `description` keep the same `for_each` key, so they are not recreated.
- **`client_cidr_block`** is now optional, because IPv6-only endpoints (`traffic_ip_address_type = "ipv6"`) don't use it. It is still required for IPv4 and dual-stack traffic.
- **Output `vpn_endpoint_security_groups`** now comes from the endpoint's `security_group_ids`.
- **ACM certificates** now carry `tags` and use `create_before_destroy`. The first apply after upgrading updates the certificates' tags in place.

The first plan after upgrading should show only in-place updates: tags on the ACM certificates, plus `client_login_banner_options` / `client_connect_options` if AWS has not stored them for the endpoint. If it shows the endpoint being replaced, check `transport_protocol`, `client_cidr_block` and the IP address types.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.3.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.11.0 |
| <a name="requirement_tls"></a> [tls](#requirement\_tls) | >= 4.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.11.0 |
| <a name="provider_tls"></a> [tls](#provider\_tls) | >= 4.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_acm_certificate.ca](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate) | resource |
| [aws_acm_certificate.server](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate) | resource |
| [aws_cloudwatch_log_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_cloudwatch_log_stream.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_stream) | resource |
| [aws_ec2_client_vpn_authorization_rule.rules](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_client_vpn_authorization_rule) | resource |
| [aws_ec2_client_vpn_endpoint.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_client_vpn_endpoint) | resource |
| [aws_ec2_client_vpn_network_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_client_vpn_network_association) | resource |
| [aws_ec2_client_vpn_route.additional](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_client_vpn_route) | resource |
| [aws_iam_saml_provider.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_saml_provider) | resource |
| [aws_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [tls_cert_request.server](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/cert_request) | resource |
| [tls_locally_signed_cert.server](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/locally_signed_cert) | resource |
| [tls_private_key.ca](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [tls_private_key.server](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/private_key) | resource |
| [tls_self_signed_cert.ca](https://registry.terraform.io/providers/hashicorp/tls/latest/docs/resources/self_signed_cert) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_associated_subnets"></a> [associated\_subnets](#input\_associated\_subnets) | List of subnets to associate with the VPN endpoint | `list(string)` | n/a | yes |
| <a name="input_description"></a> [description](#input\_description) | Resource description. Also used as the default description for authorization rules and routes. | `string` | n/a | yes |
| <a name="input_domain_name"></a> [domain\_name](#input\_domain\_name) | Domain Name to associate with ACM common name | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name to associate with various resources | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | ID of VPC to attach VPN to | `string` | n/a | yes |
| <a name="input_additional_routes"></a> [additional\_routes](#input\_additional\_routes) | A list of additional routes that should be attached to the Client VPN endpoint. `target_vpc_subnet_id` must be one of `associated_subnets`. `description` defaults to `var.description`. | <pre>list(object({<br/>    destination_cidr_block = string<br/>    target_vpc_subnet_id   = string<br/>    description            = optional(string)<br/>  }))</pre> | `[]` | no |
| <a name="input_additional_security_groups"></a> [additional\_security\_groups](#input\_additional\_security\_groups) | List of additional security groups to attach to the Client VPN endpoint | `list(string)` | `[]` | no |
| <a name="input_authorization_rules"></a> [authorization\_rules](#input\_authorization\_rules) | List of authorization rules for the Client VPN. `name` must be unique. Set exactly one of `access_group_id` or `authorize_all_groups = true`. `description` defaults to `var.description`. | <pre>list(object({<br/>    name                 = string<br/>    target_network_cidr  = string<br/>    access_group_id      = optional(string)<br/>    authorize_all_groups = optional(bool)<br/>    description          = optional(string)<br/>  }))</pre> | `[]` | no |
| <a name="input_certificate_validity_period_hours"></a> [certificate\_validity\_period\_hours](#input\_certificate\_validity\_period\_hours) | Validity period, in hours, of the self-signed CA and server certificates. Changing it replaces both certificates. | `number` | `87600` | no |
| <a name="input_client_cidr_block"></a> [client\_cidr\_block](#input\_client\_cidr\_block) | IPv4 CIDR block to assign client IP addresses from. Required unless `traffic_ip_address_type` is `ipv6`. | `string` | `null` | no |
| <a name="input_client_connect_lambda_function_arn"></a> [client\_connect\_lambda\_function\_arn](#input\_client\_connect\_lambda\_function\_arn) | ARN of a Lambda function (name must start with `AWSClientVPN-`) used as a client connect handler. Disabled when null. | `string` | `null` | no |
| <a name="input_client_login_banner_text"></a> [client\_login\_banner\_text](#input\_client\_login\_banner\_text) | Text shown in the AWS-provided client when a VPN session is established (UTF-8, up to 1400 characters). The banner is disabled when null. | `string` | `null` | no |
| <a name="input_client_route_enforcement_enabled"></a> [client\_route\_enforcement\_enabled](#input\_client\_route\_enforcement\_enabled) | Whether to enforce the endpoint's routes on connected clients, overriding conflicting routes on the device. Left to the AWS default when null. | `bool` | `null` | no |
| <a name="input_cloudwatch_log_group_kms_key_id"></a> [cloudwatch\_log\_group\_kms\_key\_id](#input\_cloudwatch\_log\_group\_kms\_key\_id) | ARN of the KMS key used to encrypt the connection log group | `string` | `null` | no |
| <a name="input_cloudwatch_log_retention_days"></a> [cloudwatch\_log\_retention\_days](#input\_cloudwatch\_log\_retention\_days) | How long to keep VPN connection logs, in days. 0 keeps them forever. | `number` | `30` | no |
| <a name="input_create_security_group"></a> [create\_security\_group](#input\_create\_security\_group) | Whether to create a security group for the Client VPN endpoint. When false, set `additional_security_groups`. | `bool` | `true` | no |
| <a name="input_disconnect_on_session_timeout"></a> [disconnect\_on\_session\_timeout](#input\_disconnect\_on\_session\_timeout) | Whether to disconnect the client when the session times out, instead of re-authenticating it. Left to the AWS default when null. | `bool` | `null` | no |
| <a name="input_dns_servers"></a> [dns\_servers](#input\_dns\_servers) | List of DNS Server for VPN | `list(string)` | `[]` | no |
| <a name="input_endpoint_ip_address_type"></a> [endpoint\_ip\_address\_type](#input\_endpoint\_ip\_address\_type) | IP address type of the Client VPN endpoint: `ipv4`, `ipv6` or `dual-stack`. Defaults to `ipv4` when unset. Changing it replaces the endpoint. | `string` | `null` | no |
| <a name="input_saml_metadata_document"></a> [saml\_metadata\_document](#input\_saml\_metadata\_document) | Optional SAML metadata document. Must include this or `saml_provider_arn` | `string` | `null` | no |
| <a name="input_saml_provider_arn"></a> [saml\_provider\_arn](#input\_saml\_provider\_arn) | Optional SAML ARN. Must include this or `saml_metadata_document` | `string` | `null` | no |
| <a name="input_self_service_portal"></a> [self\_service\_portal](#input\_self\_service\_portal) | Whether the Client VPN self-service portal is `enabled` or `disabled`. Requires `self_service_saml_provider_arn` when enabled. | `string` | `"disabled"` | no |
| <a name="input_self_service_saml_provider_arn"></a> [self\_service\_saml\_provider\_arn](#input\_self\_service\_saml\_provider\_arn) | ARN of the IAM SAML identity provider for the self-service portal. Required when `self_service_portal` is enabled. | `string` | `null` | no |
| <a name="input_session_timeout_hours"></a> [session\_timeout\_hours](#input\_session\_timeout\_hours) | Maximum VPN session duration, in hours. Valid values are 8, 10, 12 and 24. | `number` | `24` | no |
| <a name="input_split_tunnel_enabled"></a> [split\_tunnel\_enabled](#input\_split\_tunnel\_enabled) | Whether to enable split tunnelling | `bool` | `true` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Map of strings containing tags for AWS resources | `map(string)` | `{}` | no |
| <a name="input_traffic_ip_address_type"></a> [traffic\_ip\_address\_type](#input\_traffic\_ip\_address\_type) | IP address type of the traffic sent through the VPN: `ipv4`, `ipv6` or `dual-stack`. Defaults to `ipv4` when unset. Changing it replaces the endpoint. | `string` | `null` | no |
| <a name="input_transport_protocol"></a> [transport\_protocol](#input\_transport\_protocol) | The transport protocol to be used by the VPN session: `udp` or `tcp`. Changing it replaces the endpoint. | `string` | `"udp"` | no |
| <a name="input_vpn_port"></a> [vpn\_port](#input\_vpn\_port) | The port number for the Client VPN endpoint. Valid values are 443 and 1194. | `number` | `443` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_ca_certificate_pem"></a> [ca\_certificate\_pem](#output\_ca\_certificate\_pem) | PEM of the self-signed CA certificate, for building client configuration files. |
| <a name="output_cloudwatch_log_group_name"></a> [cloudwatch\_log\_group\_name](#output\_cloudwatch\_log\_group\_name) | Name of the CloudWatch log group holding connection logs. |
| <a name="output_saml_provider_arn"></a> [saml\_provider\_arn](#output\_saml\_provider\_arn) | ARN of the IAM SAML provider used by the endpoint. |
| <a name="output_server_certificate_arn"></a> [server\_certificate\_arn](#output\_server\_certificate\_arn) | ARN of the ACM server certificate. |
| <a name="output_sg_id"></a> [sg\_id](#output\_sg\_id) | The ID of the security group created for the Client VPN endpoint (null when `create_security_group` is false). |
| <a name="output_vpn_arn"></a> [vpn\_arn](#output\_vpn\_arn) | The ARN of the Client VPN endpoint. |
| <a name="output_vpn_dns_name"></a> [vpn\_dns\_name](#output\_vpn\_dns\_name) | VPN DNS name |
| <a name="output_vpn_endpoint_security_groups"></a> [vpn\_endpoint\_security\_groups](#output\_vpn\_endpoint\_security\_groups) | Security groups applied to the Client VPN endpoint's network associations. |
| <a name="output_vpn_id"></a> [vpn\_id](#output\_vpn\_id) | The ID of the Client VPN endpoint. |
| <a name="output_vpn_network_association_ids"></a> [vpn\_network\_association\_ids](#output\_vpn\_network\_association\_ids) | Map of associated subnet ID to Client VPN network association ID. |
| <a name="output_vpn_self_service_portal_url"></a> [vpn\_self\_service\_portal\_url](#output\_vpn\_self\_service\_portal\_url) | URL of the self-service portal (empty when the portal is disabled). |
<!-- END_TF_DOCS -->
