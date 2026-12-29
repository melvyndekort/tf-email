resource "aws_ses_receipt_rule_set" "main" {
  rule_set_name = "mail-receiving"
}

resource "aws_ses_active_receipt_rule_set" "main" {
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
}

resource "aws_ses_receipt_rule" "mdekort_nl_test" {
  name          = "mdekort-nl-test"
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
  after         = aws_ses_receipt_rule.mdekort_nl_test.name
  recipients    = [var.archive_subdomain]
  enabled       = true
  scan_enabled  = false

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "sent-archive/"
    position          = 1
  }
}




resource "aws_ses_receipt_rule" "dmarc_reports" {
  name          = "dmarc-reports"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = module.email_domain["dekort.dev"].receipt_rule_name
  recipients    = ["dmarc@${var.dmarc_subdomain}"]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "dmarc/"
    position          = 1
  }
}

resource "aws_ses_receipt_rule" "tlsrpt_reports" {
  name          = "tlsrpt-reports"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = aws_ses_receipt_rule.dmarc_reports.name
  recipients    = ["tlsrpt@${var.dmarc_subdomain}"]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "dmarc/"
    position          = 1
  }
}
