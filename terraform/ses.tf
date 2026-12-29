resource "aws_ses_domain_identity" "test" {
  domain = var.test_subdomain
}

resource "aws_ses_domain_dkim" "test" {
  domain = aws_ses_domain_identity.test.domain
}

resource "aws_ses_domain_identity" "archive" {
  domain = var.archive_subdomain
}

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

resource "cloudflare_dns_record" "sent_archive_spf" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = var.archive_subdomain
  type    = "TXT"
  ttl     = 300
  content = "\"v=spf1 -all\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}
