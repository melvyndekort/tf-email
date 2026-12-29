locals {
  cloudflare = data.terraform_remote_state.tf_cloudflare.outputs

  # mdekort.nl still has the rest of its records in email-infra/tf-cloudflare
  # (cutover plan §4.3, §4.4); add each group here, with an import block, as
  # it moves over.
  email_domains = {
    "melvyn.dev" = { zone_id = local.cloudflare.melvyn_dev_zone_id }
    "dekort.dev" = { zone_id = local.cloudflare.dekort_dev_zone_id }
    "mdekort.nl" = {
      zone_id    = local.cloudflare.mdekort_zone_id
      dns_groups = ["dmarc", "dkim_policy", "bimi", "tls_rpt"]
    }
  }
}

module "email_domain" {
  for_each = local.email_domains
  source   = "./modules/email_domain"

  domain                = each.key
  zone_id               = each.value.zone_id
  dns_groups            = try(each.value.dns_groups, null)
  cloudflare_account_id = local.cloudflare.cloudflare_account_id
}

# The rules' recipients do not overlap, so their order does not matter.
resource "aws_ses_receipt_rule" "inbound" {
  for_each = local.email_domains

  name          = replace(each.key, ".", "-")
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  recipients    = [each.key]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "inbound/"
    topic_arn         = aws_sns_topic.mail_delivery.arn
    position          = 1
  }

  lifecycle {
    ignore_changes = [after]
  }
}

# Lets DMARC reports for domains outside mdekort.nl be delivered to dmarc.mdekort.nl.
# RFC 7489 §7.1: the record sits under the host of the rua address, not under its parent.
resource "cloudflare_dns_record" "report_auth" {
  for_each = toset([for domain in keys(local.email_domains) : domain if !endswith(domain, "mdekort.nl")])

  zone_id = local.cloudflare.mdekort_zone_id
  name    = "${each.key}._report._dmarc.${var.dmarc_subdomain}"
  type    = "TXT"
  ttl     = 300
  content = "\"v=DMARC1\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}
