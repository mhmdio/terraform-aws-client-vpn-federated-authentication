output "sg_id" {
  description = "The ID of the security group created for the Client VPN endpoint (null when `create_security_group` is false)."
  value       = try(aws_security_group.this[0].id, null)
}

output "vpn_id" {
  description = "The ID of the Client VPN endpoint."
  value       = aws_ec2_client_vpn_endpoint.this.id
}

output "vpn_arn" {
  description = "The ARN of the Client VPN endpoint."
  value       = aws_ec2_client_vpn_endpoint.this.arn
}

output "vpn_dns_name" {
  description = "VPN DNS name"
  value       = aws_ec2_client_vpn_endpoint.this.dns_name
}

output "vpn_endpoint_security_groups" {
  description = "Security groups applied to the Client VPN endpoint's network associations."
  value       = aws_ec2_client_vpn_endpoint.this.security_group_ids
}

output "vpn_self_service_portal_url" {
  description = "URL of the self-service portal (empty when the portal is disabled)."
  value       = aws_ec2_client_vpn_endpoint.this.self_service_portal_url
}

output "vpn_network_association_ids" {
  description = "Map of associated subnet ID to Client VPN network association ID."
  value       = { for subnet_id, association in aws_ec2_client_vpn_network_association.this : subnet_id => association.association_id }
}

output "saml_provider_arn" {
  description = "ARN of the IAM SAML provider used by the endpoint."
  value       = local.saml_provider_arn
}

output "server_certificate_arn" {
  description = "ARN of the ACM server certificate."
  value       = aws_acm_certificate.server.arn
}

output "ca_certificate_pem" {
  description = "PEM of the self-signed CA certificate, for building client configuration files."
  value       = tls_self_signed_cert.ca.cert_pem
}

output "cloudwatch_log_group_name" {
  description = "Name of the CloudWatch log group holding connection logs."
  value       = aws_cloudwatch_log_group.this.name
}
