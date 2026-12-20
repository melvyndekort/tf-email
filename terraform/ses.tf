resource "aws_ses_domain_identity" "test" {
  domain = var.test_subdomain
}

resource "aws_ses_domain_dkim" "test" {
  domain = aws_ses_domain_identity.test.domain
}

# Receive-only identity for the outbound-archive BCC subdomain. No DKIM here -
# this subdomain never sends, only receives the self-addressed BCC copy, so
# only domain verification (TXT) is needed, not DKIM signing.
resource "aws_ses_domain_identity" "archive" {
  domain = var.archive_subdomain
}
