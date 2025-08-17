variable "tailscale_oauth_client_id" {
  description = "Tailscale OAUTH client ID"
  type        = string
  sensitive   = true
}

variable "tailscale_oauth_client_secret" {
  description = "Tailscale OAUTH client secret"
  type        = string
  sensitive   = true
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token"
  type        = string
  sensitive   = true
}

variable "domain" {
  description = "Domain to manage"
  type        = string
}

variable "domain_prefix" {
  description = "Domain prefix for internal resources"
  type        = string
}
