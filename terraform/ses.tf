# SES identity for the test subdomain only (architecture doc §12 step 2 /
# §1.1 "Migration sequencing" — build and prove the new account fully
# against a test subdomain before touching live mdekort.nl). The production
# mdekort.nl identity and receipt rule set are created, but deliberately not
# activated, in a later PR once this is proven end-to-end.
resource "aws_ses_domain_identity" "test" {
  domain = var.test_subdomain
}

resource "aws_ses_domain_dkim" "test" {
  domain = aws_ses_domain_identity.test.domain
}
