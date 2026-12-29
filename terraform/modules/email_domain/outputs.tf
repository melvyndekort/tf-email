output "verification_token" {
  description = "TXT record value for _amazonses.<domain> domain verification"
  value       = aws_ses_domain_identity.this.verification_token
}

output "dkim_tokens" {
  description = "The 3 DKIM tokens for the domain"
  value       = aws_ses_domain_dkim.this.dkim_tokens
}

output "receipt_rule_name" {
  description = "Name of the inbound receipt rule"
  value       = aws_ses_receipt_rule.this.name
}
