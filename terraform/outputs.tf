output "test_domain_identity_arn" {
  description = "ARN of the test-subdomain SES domain identity"
  value       = aws_ses_domain_identity.test.arn
}

output "test_domain_verification_token" {
  description = "TXT record value for _amazonses.<test_subdomain> domain verification"
  value       = aws_ses_domain_identity.test.verification_token
}

output "test_domain_dkim_tokens" {
  description = "The 3 DKIM tokens — CNAME <token>._domainkey.<test_subdomain> -> <token>.dkim.amazonses.com"
  value       = aws_ses_domain_dkim.test.dkim_tokens
}

output "postfix_smtp_username" {
  description = "IAM access key ID — use as the SMTP username for Postfix's submission -> SES relay (§6.8b). One-time: copy into homelab's SOPS secrets for compute-1, then this output doesn't need to be read again until rotation."
  value       = aws_iam_access_key.postfix_smtp.id
  sensitive   = true
}

output "postfix_smtp_password" {
  description = "SES SMTP v4 password derived from the IAM secret key — use as the SMTP password for Postfix's submission -> SES relay (§6.8b). One-time: copy into homelab's SOPS secrets for compute-1, then this output doesn't need to be read again until rotation."
  value       = aws_iam_access_key.postfix_smtp.ses_smtp_password_v4
  sensitive   = true
}

output "archive_domain_verification_token" {
  description = "TXT record value for _amazonses.<archive_subdomain> domain verification"
  value       = aws_ses_domain_identity.archive.verification_token
}

output "domain_verification_token" {
  description = "TXT record value for _amazonses.<domain> domain verification"
  value       = module.email_domain["mdekort.nl"].verification_token
}

output "domain_dkim_tokens" {
  description = "The 3 DKIM tokens for the production domain"
  value       = module.email_domain["mdekort.nl"].dkim_tokens
}

output "melvyn_dev_domain_verification_token" {
  description = "TXT record value for _amazonses.melvyn.dev domain verification"
  value       = module.email_domain["melvyn.dev"].verification_token
}

output "melvyn_dev_domain_dkim_tokens" {
  description = "The 3 DKIM tokens for melvyn.dev"
  value       = module.email_domain["melvyn.dev"].dkim_tokens
}

output "dekort_dev_domain_verification_token" {
  description = "TXT record value for _amazonses.dekort.dev domain verification"
  value       = module.email_domain["dekort.dev"].verification_token
}

output "dekort_dev_domain_dkim_tokens" {
  description = "The 3 DKIM tokens for dekort.dev"
  value       = module.email_domain["dekort.dev"].dkim_tokens
}
