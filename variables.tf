variable "region" {
  description = "The region to deploy resources"
  type        = string
}

variable "google_credentials_tunnel_key_json" {
  description = "Google service account JSON key used for Secret Manager access."
  type        = string
  sensitive   = true
  nullable    = false
}

variable "secret_manager_project_id" {
  description = "Google project id for Secret Manager tunnel tokens."
  type        = string
  nullable = false
}

variable "emit_tunnel_secret_sync_events" {
  description = "Backward-compatible switch for synthetic vault-sync events. Events are emitted when this is true or when a vault_sync_event_url is configured."
  type        = bool
  default     = false
  nullable    = false
}

variable "vault_sync_grant_invoker_binding" {
  description = "When true, attempt to manage Cloud Run invoker IAM binding for the vault-sync service."
  type        = bool
  default     = false
  nullable    = false
}

variable "vault_sync_invoker_service_account" {
  description = "Optional service account email to impersonate when minting vault-sync ID tokens."
  type        = string
  default     = ""
}

variable "vault_sync_event_url" {
  description = "Webhook URL for synthetic vault-sync events (for example https://vault-sync-run-container-.../)."
  type        = string
  default     = ""

  validation {
    condition     = var.vault_sync_event_url == "" || can(regex("^https://", trimspace(var.vault_sync_event_url)))
    error_message = "vault_sync_event_url must be blank or a valid https URL."
  }
}

variable "vault_sync_event_token" {
  description = "Optional bearer token for the vault sync webhook."
  type        = string
  sensitive   = true
  default     = ""
}

variable "vault_sync_service_name" {
  description = "Cloud Run service name to auto-discover the vault-sync webhook URL."
  type        = string
  default     = ""
}

variable "vault_sync_service_project" {
  description = "Optional GCP project that hosts the vault-sync Cloud Run service used for synthetic events."
  type        = string
  default     = ""
}

variable "vault_sync_service_region" {
  description = "Cloud Run region for vault-sync service discovery. If unset, discovery searches all managed regions."
  type        = string
  default     = ""
}

variable "vault_sync_event_url_secret_name" {
  description = "Secret Manager secret name for vault-sync webhook URL."
  type        = string
  default     = "vault-sync-event-url"
}

variable "vault_sync_event_token_secret_name" {
  description = "Secret Manager secret name for vault-sync bearer token."
  type        = string
  default     = "vault-sync-event-token"
}

variable "vault_sync_event_fallback_sync_all" {
  description = "Also call /sync-all after synthetic event emit, for reconciliation when per-secret events are not processed."
  type        = bool
  default     = true
}

variable "cloudflare_token" {
  description = "cloudflare token"
  type        = string
  nullable = false
}

variable "cloudflare_account_id" {
  description = "Cloudflare account id"
  type        = string
  nullable = false
}

variable "cloudflare_zone_id" {
  description = "cloudflare worker zone id"
  type        = string
  nullable = false
}

variable "domain" {
  description = "Zone domain used to build tunnel public hostnames (for example, example.com)."
  type        = string
  default     = ""
}

variable "cloudflare_tunnels" {
  description = "Reusable map of Cloudflare tunnels to create."
  type = map(object({
    name              = string
    dns_record_name   = string
    public_hostname   = optional(string, "")
    service           = string
    secret            = optional(string, "")
    create_gcp_secret = optional(bool, true)
    gcp_secret_id     = optional(string, "")
    proxied           = optional(bool, true)
    additional_ingress = optional(map(object({
      service = string
      path    = string
    })), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for tunnel in values(var.cloudflare_tunnels) :
      trimspace(tunnel.name) != "" &&
      trimspace(tunnel.dns_record_name) != "" &&
      trimspace(tunnel.service) != "" &&
      can(regex("^https?://", trimspace(tunnel.service)))
    ])
    error_message = "Each tunnel must set name, dns_record_name, and service (service must start with http:// or https://)."
  }

  validation {
    condition = alltrue([
      for key, tunnel in var.cloudflare_tunnels :
      !try(tunnel.create_gcp_secret, true) || (
        trimspace(try(tunnel.gcp_secret_id, "")) == "" ||
        can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,254}$", trimspace(try(tunnel.gcp_secret_id, ""))))
      )
    ])
    error_message = "gcp_secret_id must be a valid Secret Manager ID when create_gcp_secret is true."
  }
}
