# IAM user + SMTP credentials so Postfix on compute-1 can relay outbound mail
# through SES sending (architecture doc §6.8b, §12 step 2 "SES SMTP credentials
# for Postfix"). Scoped to ses:SendRawEmail only - this identity can send, never
# manage SES configuration.

resource "aws_iam_user" "postfix_smtp" {
  name = "postfix-smtp-relay"
}

resource "aws_iam_user_policy" "postfix_smtp_send" {
  name = "ses-send-raw-email"
  user = aws_iam_user.postfix_smtp.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ses:SendRawEmail"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_access_key" "postfix_smtp" {
  user = aws_iam_user.postfix_smtp.name
}
