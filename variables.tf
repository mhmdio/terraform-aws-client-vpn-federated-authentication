################################################################################
# General
################################################################################

variable "name" {
  description = "Name to associate with various resources"
  type        = string
}

variable "description" {
  description = "Resource description. Also used as the default description for authorization rules and routes."
  type        = string
}

variable "tags" {
  default     = {}
  description = "Map of strings containing tags for AWS resources"
  type        = map(string)
}

################################################################################
# Certificates
################################################################################

variable "domain_name" {
  description = "Domain Name to associate with ACM common name"
  type        = string
}

variable "certificate_validity_period_hours" {
  default     = 87600
  description = "Validity period, in hours, of the self-signed CA and server certificates. Changing it replaces both certificates."
  type        = number
}

################################################################################
# Authentication
################################################################################

variable "saml_metadata_document" {
  default     = null
  description = "Optional SAML metadata document. Must include this or `saml_provider_arn`"
  type        = string
}

variable "saml_provider_arn" {
  default     = null
  description = "Optional SAML ARN. Must include this or `saml_metadata_document`"
  type        = string
}

variable "self_service_portal" {
  default     = "disabled"
  description = "Whether the Client VPN self-service portal is `enabled` or `disabled`. Requires `self_service_saml_provider_arn` when enabled."
  type        = string

  validation {
    condition     = contains(["enabled", "disabled"], var.self_service_portal)
    error_message = "self_service_portal must be \"enabled\" or \"disabled\"."
  }
}

variable "self_service_saml_provider_arn" {
  default     = null
  description = "ARN of the IAM SAML identity provider for the self-service portal. Required when `self_service_portal` is enabled."
  type        = string
}

################################################################################
# Endpoint
################################################################################

variable "vpc_id" {
  type        = string
  description = "ID of VPC to attach VPN to"
}

variable "client_cidr_block" {
  default     = null
  description = "IPv4 CIDR block to assign client IP addresses from. Required unless `traffic_ip_address_type` is `ipv6`."
  type        = string
}

variable "endpoint_ip_address_type" {
  default     = null
  description = "IP address type of the Client VPN endpoint: `ipv4`, `ipv6` or `dual-stack`. Defaults to `ipv4` when unset. Changing it replaces the endpoint."
  type        = string

  validation {
    condition     = contains(["ipv4", "ipv6", "dual-stack"], coalesce(var.endpoint_ip_address_type, "ipv4"))
    error_message = "endpoint_ip_address_type must be \"ipv4\", \"ipv6\" or \"dual-stack\"."
  }
}

variable "traffic_ip_address_type" {
  default     = null
  description = "IP address type of the traffic sent through the VPN: `ipv4`, `ipv6` or `dual-stack`. Defaults to `ipv4` when unset. Changing it replaces the endpoint."
  type        = string

  validation {
    condition     = contains(["ipv4", "ipv6", "dual-stack"], coalesce(var.traffic_ip_address_type, "ipv4"))
    error_message = "traffic_ip_address_type must be \"ipv4\", \"ipv6\" or \"dual-stack\"."
  }
}

variable "split_tunnel_enabled" {
  default     = true
  description = "Whether to enable split tunnelling"
  type        = bool
}

variable "dns_servers" {
  type        = list(string)
  description = "List of DNS Server for VPN"
  default     = []
}

variable "transport_protocol" {
  type        = string
  description = "The transport protocol to be used by the VPN session: `udp` or `tcp`. Changing it replaces the endpoint."
  default     = "udp"

  validation {
    condition     = contains(["udp", "tcp"], var.transport_protocol)
    error_message = "transport_protocol must be \"udp\" or \"tcp\"."
  }
}

variable "vpn_port" {
  type        = number
  description = "The port number for the Client VPN endpoint. Valid values are 443 and 1194."
  default     = 443

  validation {
    condition     = contains([443, 1194], var.vpn_port)
    error_message = "vpn_port must be 443 or 1194."
  }
}

variable "session_timeout_hours" {
  type        = number
  description = "Maximum VPN session duration, in hours. Valid values are 8, 10, 12 and 24."
  default     = 24

  validation {
    condition     = contains([8, 10, 12, 24], var.session_timeout_hours)
    error_message = "session_timeout_hours must be 8, 10, 12 or 24."
  }
}

variable "disconnect_on_session_timeout" {
  type        = bool
  description = "Whether to disconnect the client when the session times out, instead of re-authenticating it. Left to the AWS default when null."
  default     = null
}

variable "client_login_banner_text" {
  type        = string
  description = "Text shown in the AWS-provided client when a VPN session is established (UTF-8, up to 1400 characters). The banner is disabled when null."
  default     = null

  validation {
    condition     = length(coalesce(var.client_login_banner_text, " ")) <= 1400
    error_message = "client_login_banner_text must be at most 1400 characters."
  }
}

variable "client_connect_lambda_function_arn" {
  type        = string
  description = "ARN of a Lambda function (name must start with `AWSClientVPN-`) used as a client connect handler. Disabled when null."
  default     = null
}

variable "client_route_enforcement_enabled" {
  type        = bool
  description = "Whether to enforce the endpoint's routes on connected clients, overriding conflicting routes on the device. Left to the AWS default when null."
  default     = null
}

################################################################################
# Network
################################################################################

variable "associated_subnets" {
  type        = list(string)
  description = "List of subnets to associate with the VPN endpoint"
}

variable "create_security_group" {
  default     = true
  description = "Whether to create a security group for the Client VPN endpoint. When false, set `additional_security_groups`."
  type        = bool
}

variable "additional_security_groups" {
  default     = []
  description = "List of additional security groups to attach to the Client VPN endpoint"
  type        = list(string)
}

variable "authorization_rules" {
  type = list(object({
    name                 = string
    target_network_cidr  = string
    access_group_id      = optional(string)
    authorize_all_groups = optional(bool)
    description          = optional(string)
  }))
  default     = []
  description = "List of authorization rules for the Client VPN. `name` must be unique. Set exactly one of `access_group_id` or `authorize_all_groups = true`. `description` defaults to `var.description`."

  validation {
    condition = alltrue([
      for rule in var.authorization_rules :
      (rule.access_group_id != null) != (rule.authorize_all_groups == true)
    ])
    error_message = "Each authorization rule must set exactly one of `access_group_id` or `authorize_all_groups = true`."
  }

  validation {
    condition     = length(distinct([for rule in var.authorization_rules : rule.name])) == length(var.authorization_rules)
    error_message = "Authorization rule names must be unique."
  }
}

variable "additional_routes" {
  default     = []
  description = "A list of additional routes that should be attached to the Client VPN endpoint. `target_vpc_subnet_id` must be one of `associated_subnets`. `description` defaults to `var.description`."

  type = list(object({
    destination_cidr_block = string
    target_vpc_subnet_id   = string
    description            = optional(string)
  }))
}

################################################################################
# Logging
################################################################################

variable "cloudwatch_log_retention_days" {
  default     = 30
  description = "How long to keep VPN connection logs, in days. 0 keeps them forever."
  type        = number

  validation {
    condition = contains(
      [0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653],
      var.cloudwatch_log_retention_days
    )
    error_message = "Invalid value. Possible values are: 0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288 and 3653."
  }
}

variable "cloudwatch_log_group_kms_key_id" {
  default     = null
  description = "ARN of the KMS key used to encrypt the connection log group"
  type        = string
}
