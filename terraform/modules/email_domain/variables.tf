variable "domain" {
  description = "Mail domain, e.g. melvyn.dev. Also names the receipt rule (dots become dashes)."
  type        = string
}

variable "zone_id" {
  description = "Cloudflare zone ID that holds the domain's records."
  type        = string
}

variable "dns_groups" {
  description = <<-EOT
    Record groups this module manages in Cloudflare. A group that is not listed
    creates nothing, so records that still live in another repo are left alone
    until they are migrated: add the group here together with an import block.
  EOT
  type        = set(string)
  default     = []

  validation {
    condition = length(setsubtract(var.dns_groups, [
      "verification", "dkim", "mx", "spf", "mail_from", "mta_sts",
      "dmarc", "report_auth", "dkim_policy", "bimi", "tls_rpt",
    ])) == 0
    error_message = "dns_groups may only contain: verification, dkim, mx, spf, mail_from, mta_sts, dmarc, report_auth, dkim_policy, bimi, tls_rpt."
  }

  validation {
    condition     = !contains(var.dns_groups, "mail_from") || var.mail_from_subdomain != null
    error_message = "The mail_from group needs mail_from_subdomain."
  }

  validation {
    condition     = !contains(var.dns_groups, "report_auth") || var.report_auth_zone_id != null
    error_message = "The report_auth group needs report_auth_zone_id."
  }

  validation {
    condition     = !contains(var.dns_groups, "mta_sts") || var.cloudflare_account_id != null
    error_message = "The mta_sts group needs cloudflare_account_id."
  }
}

variable "mail_from_subdomain" {
  description = "Custom MAIL FROM subdomain label (e.g. \"mail\"). Null means no custom MAIL FROM."
  type        = string
  default     = null
}

variable "receipt_rule_set_name" {
  description = "SES receipt rule set the inbound rule is added to."
  type        = string
}

variable "mail_bucket" {
  description = "S3 bucket that receives inbound mail under inbound/."
  type        = string
}

variable "mail_topic_arn" {
  description = "SNS topic notified for every inbound message."
  type        = string
}

variable "reporting_domain" {
  description = "Domain whose dmarc@ and tlsrpt@ mailboxes receive DMARC and TLS-RPT reports."
  type        = string
  default     = "dmarc.mdekort.nl"
}

variable "report_auth_zone_id" {
  description = "Zone of the reporting domain, for the external report-authorization record. Only needed when it differs from this domain's zone."
  type        = string
  default     = null
}

variable "mx_host" {
  description = "Inbound SES endpoint used for the MX record."
  type        = string
  default     = "inbound-smtp.eu-west-1.amazonaws.com"
}

variable "spf" {
  description = "SPF policy for the domain."
  type        = string
  default     = "v=spf1 include:amazonses.com ~all"
}

variable "bimi_base_url" {
  description = "Where the per-domain BIMI logos are served from; the file is bimi-<domain with dashes>.svg."
  type        = string
  default     = "https://mta-sts.mdekort.nl"
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID, for the MTA-STS Pages custom domain."
  type        = string
  default     = null
}

variable "mta_sts_project" {
  description = "Cloudflare Pages project that serves the shared MTA-STS policy."
  type        = string
  default     = "mta-sts-mdekort-nl"
}

variable "mta_sts_id" {
  description = "MTA-STS policy id; bump it whenever the published policy changes."
  type        = string
  default     = "20261221001"
}
