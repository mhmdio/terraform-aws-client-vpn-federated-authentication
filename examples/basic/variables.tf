variable "saml_provider_arn" {
  description = "ARN of an existing IAM SAML provider. Used when saml-metadata.xml is not present next to this example."
  type        = string
  default     = "arn:aws:iam::123456789012:saml-provider/example"
}

variable "admin_group_id" {
  description = "ID of the identity provider group allowed to reach every network (as sent in the SAML assertion)."
  type        = string
  default     = "00000000-0000-0000-0000-000000000000"
}
