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
