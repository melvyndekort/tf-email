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

resource "aws_ses_domain_identity" "melvyn_dev" {
  domain = var.melvyn_dev_domain
}

resource "aws_ses_domain_dkim" "melvyn_dev" {
  domain = aws_ses_domain_identity.melvyn_dev.domain
}

resource "aws_ses_domain_identity" "dekort_dev" {
  domain = var.dekort_dev_domain
}

resource "aws_ses_domain_dkim" "dekort_dev" {
  domain = aws_ses_domain_identity.dekort_dev.domain
}

resource "aws_ses_domain_identity" "dmarc" {
  domain = var.dmarc_subdomain
}
