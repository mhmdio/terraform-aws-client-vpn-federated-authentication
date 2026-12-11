# Basic Example

Creates a VPC with two private subnets and a Client VPN endpoint using SAML federated authentication.

Put the SAML metadata exported from your identity provider in `saml-metadata.xml` next to this file. Otherwise, set `saml_provider_arn` to an existing IAM SAML provider. Set `admin_group_id` to the group ID your identity provider sends in the SAML assertion.

```bash
terraform init
terraform plan
terraform apply
terraform destroy
```
