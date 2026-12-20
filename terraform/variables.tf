variable "test_subdomain" {
  description = "Test subdomain used to prove the AWS pipeline end-to-end before touching the production mdekort.nl identity/rule set (architecture doc §12 step 2)"
  type        = string
  default     = "test.mdekort.nl"
}
