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

