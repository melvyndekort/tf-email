resource "aws_ssm_parameter" "delivery_client_cert" {
  name  = "/email/delivery/client-cert"
  type  = "SecureString"
  value = local.secrets.delivery_client_cert
}

resource "aws_ssm_parameter" "delivery_client_key" {
  name  = "/email/delivery/client-key"
  type  = "SecureString"
  value = local.secrets.delivery_client_key
}

resource "aws_ssm_parameter" "postfix_smtp_username" {
  name  = "/email/postfix/smtp-username"
  type  = "SecureString"
  value = aws_iam_access_key.postfix_smtp.id
}

resource "aws_ssm_parameter" "postfix_smtp_password" {
  name  = "/email/postfix/smtp-password"
  type  = "SecureString"
  value = aws_iam_access_key.postfix_smtp.ses_smtp_password_v4
}
