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
