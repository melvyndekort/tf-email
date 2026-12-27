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

variable "domain" {
  description = "Production mail domain"
  type        = string
  default     = "mdekort.nl"
}

variable "melvyn_dev_domain" {
  description = "Secondary domain, migrating onto this pipeline ahead of the mdekort.nl MX cutover (architecture doc §1.1, cutover doc §4.2 item 19) - aliased to melvyn@mdekort.nl, not its own mailboxes"
  type        = string
  default     = "melvyn.dev"
}

variable "dekort_dev_domain" {
  description = "Secondary domain, migrating onto this pipeline ahead of the mdekort.nl MX cutover (architecture doc §1.1, cutover doc §4.2 item 19) - aliased to melvyn@mdekort.nl, not its own mailboxes"
  type        = string
  default     = "dekort.dev"
}

variable "delivery_paused" {
  description = "Stop the delivery pipe so inbound mail is held in SQS (14 days) instead of being delivered"
  type        = bool
  default     = false
}
