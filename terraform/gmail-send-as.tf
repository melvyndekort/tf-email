# SMTP credentials for Gmail's "Send mail as" (one per family member, so a lost or
# misused credential is revoked on its own). Gmail sends through SES with these,
# using the mdekort.nl identity in this account (DKIM and bounce. MAIL FROM).
# Replaces the gmail-* users in email-infra (management account).
# Like the Postfix relay user, there is deliberately no ses:FromAddress restriction
# (architecture §8.5).
resource "aws_iam_user" "gmail_send_as" {
  for_each = local.routing_members

  name = "gmail-${each.key}"
  path = "/ses/"
}

resource "aws_iam_user_policy" "gmail_send_as" {
  for_each = local.routing_members

  name = "ses-send-raw-email"
  user = aws_iam_user.gmail_send_as[each.key].name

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

resource "aws_iam_access_key" "gmail_send_as" {
  for_each = local.routing_members

  user = aws_iam_user.gmail_send_as[each.key].name
}
