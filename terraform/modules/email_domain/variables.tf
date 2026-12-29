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

variable "mx_records" {
  description = "Inbound MX records, keyed for stable state addresses. Defaults to SES receiving; a domain whose mail is still forwarded elsewhere (mdekort.nl: Cloudflare Email Routing) overrides it."
  type = map(object({
    content  = string
    priority = number
  }))
  nullable = false
  default = {
    mx = { content = "inbound-smtp.eu-west-1.amazonaws.com", priority = 10 }
  }
}

variable "spf" {
  description = "SPF record. Defaults to SES-only; override for a domain that also sends or forwards through another provider."
  type        = string
  nullable    = false
  default     = "v=spf1 include:amazonses.com ~all"
}
