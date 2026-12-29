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

output "gmail_send_as_credentials" {
  description = "Gmail 'Send mail as' SMTP credentials per family member: server email-smtp.eu-west-1.amazonaws.com, port 587 (TLS), username and SES SMTP v4 password. Read with `terraform output -json gmail_send_as_credentials`, enter once in Gmail (Settings > Accounts > Send mail as > edit info), then no need to read again until rotation."
  sensitive   = true
  value = {
    for name, key in aws_iam_access_key.gmail_send_as : name => {
      username = key.id
      password = key.ses_smtp_password_v4
    }
  }
}
