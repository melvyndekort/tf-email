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

# DNS for the test and sent-archive subdomains, adopted from tf-cloudflare.
resource "cloudflare_dns_record" "test_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name     = var.test_subdomain
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "inbound-smtp.eu-west-1.amazonaws.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "test_verification" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "_amazonses.${var.test_subdomain}"
  type    = "TXT"
  ttl     = 300
  content = "\"${aws_ses_domain_identity.test.verification_token}\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "test_dkim" {
  for_each = toset(aws_ses_domain_dkim.test.dkim_tokens)

  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "${each.value}._domainkey.${var.test_subdomain}"
  type    = "CNAME"
  ttl     = 300
  proxied = false
  content = "${each.value}.dkim.amazonses.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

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
  to = cloudflare_dns_record.test_mx
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/8f8ebc6a4ea8d486a9aad768e0d8cf0f"
}

import {
  to = cloudflare_dns_record.test_verification
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/74b3d685abeddcfc541d4cdb82b27a01"
}

import {
  to = cloudflare_dns_record.sent_archive_mx
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/0c5cfb6fc1490116f9628423dfcabf03"
}

import {
  to = cloudflare_dns_record.sent_archive_verification
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/a8d5bb9640022276249e8da31dce83b6"
}

import {
  to = cloudflare_dns_record.test_dkim["6qy5xq4sp5myjhykmz23rxqe3dwwhejn"]
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/f60fd53fc3e2730ba0b0edebfdab3098"
}

import {
  to = cloudflare_dns_record.test_dkim["r4ahl4hghuy33ev6sucbo3vw5hlels35"]
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/af62a38ebf6eed99f64292155735e9e4"
}

import {
  to = cloudflare_dns_record.test_dkim["zgmwqexg7jnwaujbdru7dfslrhrtjlpu"]
  id = "${data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id}/21f77a48dee97521344bfc3c00118b5e"
}
