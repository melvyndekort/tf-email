resource "aws_ses_receipt_rule_set" "main" {
  rule_set_name = "mail-receiving"
}

resource "aws_ses_active_receipt_rule_set" "main" {
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
}

resource "aws_ses_receipt_rule" "family_test" {
  name          = "family-test"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  recipients    = [var.test_subdomain]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "inbound/"
    topic_arn         = aws_sns_topic.mail_delivery.arn
    position          = 1
  }
}

resource "aws_ses_receipt_rule" "sent_archive" {
  name          = "sent-archive"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = aws_ses_receipt_rule.family_test.name
  recipients    = [var.archive_subdomain]
  enabled       = true
  scan_enabled  = false

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "sent-archive/"
    position          = 1
  }
}

resource "aws_ses_receipt_rule" "family" {
  name          = "family"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = aws_ses_receipt_rule.sent_archive.name
  recipients    = [var.domain]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "inbound/"
    topic_arn         = aws_sns_topic.mail_delivery.arn
    position          = 1
  }
}

# melvyn.dev and dekort.dev (cutover doc §4.2 item 19): same pipeline as "family",
# but mail only resolves via the alias @melvyn@mdekort.nl set up in homelab's
# Postfix config (item 20) - there are no dedicated mailboxes for these domains.
resource "aws_ses_receipt_rule" "melvyn_dev" {
  name          = "melvyn-dev"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = aws_ses_receipt_rule.family.name
  recipients    = [var.melvyn_dev_domain]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "inbound/"
    topic_arn         = aws_sns_topic.mail_delivery.arn
    position          = 1
  }
}

resource "aws_ses_receipt_rule" "dekort_dev" {
  name          = "dekort-dev"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = aws_ses_receipt_rule.melvyn_dev.name
  recipients    = [var.dekort_dev_domain]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "inbound/"
    topic_arn         = aws_sns_topic.mail_delivery.arn
    position          = 1
  }
}
