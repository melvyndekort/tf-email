variable "test_subdomain" {
  description = "Test subdomain used to prove the AWS pipeline end-to-end before touching the production mdekort.nl identity/rule set (architecture doc §12 step 2)"
  type        = string
  default     = "test.mdekort.nl"
}

variable "archive_subdomain" {
  description = "Dead-end subdomain used for the outbound-archive BCC (architecture doc §3, §6.8, §12 step 5) - receives a copy of every sent message via S3 only, no SNS/Lambda, never delivered to a mailbox"
  type        = string
  default     = "sent-archive.mdekort.nl"
}

variable "delivery_paused" {
  description = "Stop the delivery pipe so inbound mail is held in SQS (14 days) instead of being delivered"
  type        = bool
  default     = false
}

variable "dmarc_subdomain" {
  description = "Subdomain used for DMARC aggregate and TLS-RPT report collection"
  type        = string
  default     = "dmarc.mdekort.nl"
}

variable "mdekort_inbound" {
  description = "Where mdekort.nl's inbound mail goes: \"cloudflare\" (Cloudflare Email Routing forwarding to Gmail, the state until the cutover) or \"ses\" (the SES pipeline to Postfix/Dovecot). Flipping it is the cutover's DNS step (family-email-cutover.md); the Email Routing destination addresses are kept either way so a rollback needs no re-verification."
  type        = string
  default     = "cloudflare"

  validation {
    condition     = contains(["cloudflare", "ses"], var.mdekort_inbound)
    error_message = "mdekort_inbound must be \"cloudflare\" or \"ses\"."
  }
}
