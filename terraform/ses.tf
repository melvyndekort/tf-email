resource "aws_ses_domain_identity" "test" {
  domain = var.test_subdomain
}

resource "aws_ses_domain_dkim" "test" {
  domain = aws_ses_domain_identity.test.domain
}

resource "aws_ses_domain_identity" "archive" {
  domain = var.archive_subdomain
}

resource "aws_ses_domain_identity" "production" {
  domain = var.domain
}

resource "aws_ses_domain_dkim" "production" {
  domain = aws_ses_domain_identity.production.domain
}
