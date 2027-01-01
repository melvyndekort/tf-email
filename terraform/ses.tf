resource "aws_ses_domain_identity" "archive" {
  domain = var.archive_subdomain
}

resource "aws_ses_receipt_rule_set" "main" {
  rule_set_name = "mail-receiving"
}

resource "aws_ses_active_receipt_rule_set" "main" {
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
}

resource "aws_ses_receipt_rule" "sent_archive" {
  name          = "sent-archive"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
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

# DNS for the sent-archive subdomain, adopted from tf-cloudflare.
resource "cloudflare_dns_record" "sent_archive_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name     = var.archive_subdomain
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "inbound-smtp.eu-west-1.amazonaws.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "sent_archive_verification" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "_amazonses.${var.archive_subdomain}"
  type    = "TXT"
  ttl     = 300
  content = "\"${aws_ses_domain_identity.archive.verification_token}\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

import {
  to = cloudflare_dns_record.sent_archive_mx
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/0c5cfb6fc1490116f9628423dfcabf03"
}

import {
  to = cloudflare_dns_record.sent_archive_verification
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/a8d5bb9640022276249e8da31dce83b6"
}
