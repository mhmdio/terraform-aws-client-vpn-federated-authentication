output "vpn_id" {
  description = "The ID of the Client VPN endpoint."
  value       = module.client_vpn.vpn_id
}

output "vpn_dns_name" {
  description = "VPN DNS name"
  value       = module.client_vpn.vpn_dns_name
}
