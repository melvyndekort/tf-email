variable "domain" {
  type = string
}

variable "zone_id" {
  description = "Cloudflare zone of the domain"
  type        = string
}

variable "cloudflare_account_id" {
  type = string
}

variable "dns_groups" {
  description = "Record groups managed here. Defaults to all; a domain whose records still live elsewhere lists only the groups it owns, and adds the rest together with an import block as they migrate."
  type        = set(string)
  nullable    = false
  default = [
    "verification", "dkim", "mx", "spf", "mail_from", "mta_sts",
    "dmarc", "dkim_policy", "bimi", "tls_rpt",
  ]
}
