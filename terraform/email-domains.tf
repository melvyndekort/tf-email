locals {
  cloudflare      = data.terraform_remote_state.tf_cloudflare.outputs
  mta_sts_project = "mta-sts-mdekort-nl"

  # mdekort.nl's inbound is chosen by var.mdekort_inbound: "cloudflare" keeps
  # Cloudflare Email Routing (its MX and SPF include, plus the rules in
  # email-routing.tf); "ses" uses the module defaults (SES MX, SES-only SPF).
  # Everything else about the SES pipeline for mdekort.nl is always in place.
  mdekort_cloudflare_inbound = var.mdekort_inbound == "cloudflare"

  email_domains = {
    "melvyn.dev" = { zone_id = local.cloudflare.melvyn_dev_zone_id }
    "dekort.dev" = { zone_id = local.cloudflare.dekort_dev_zone_id }
    "mdekort.nl" = {
      zone_id    = local.cloudflare.mdekort_zone_id
      dns_groups = ["verification", "dkim", "mx", "spf", "mail_from", "mta_sts", "dmarc", "dkim_policy", "bimi", "tls_rpt"]
      mx_records = local.mdekort_cloudflare_inbound ? {
        mx_route1 = { content = "route1.mx.cloudflare.net", priority = 37 }
        mx_route2 = { content = "route2.mx.cloudflare.net", priority = 47 }
        mx_route3 = { content = "route3.mx.cloudflare.net", priority = 2 }
      } : null
      spf = local.mdekort_cloudflare_inbound ? "v=spf1 include:_spf.mx.cloudflare.net include:amazonses.com ~all" : null
    }
  }
}

module "email_domain" {
  for_each = local.email_domains
  source   = "./modules/email_domain"

  domain                = each.key
  zone_id               = each.value.zone_id
  dns_groups            = try(each.value.dns_groups, null)
  mx_records            = try(each.value.mx_records, null)
  spf                   = try(each.value.spf, null)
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

# Adopted from tf-cloudflare (verification, DKIM) and email-infra (MTA-STS),
# which dropped them with `removed { destroy = false }`.

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["verification"]
  id = "${local.cloudflare.mdekort_zone_id}/f328cdbee9ea704cf75bd228ef48cb9e"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["dkim-0"]
  id = "${local.cloudflare.mdekort_zone_id}/e78fe138307891825469e2249fb64bff"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["dkim-1"]
  id = "${local.cloudflare.mdekort_zone_id}/5d436abdc312927a6fbc0dd8d8441c72"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["dkim-2"]
  id = "${local.cloudflare.mdekort_zone_id}/92ef8c05f702ea712a8d26930dda9dce"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["mta_sts_cname"]
  id = "${local.cloudflare.mdekort_zone_id}/e666393aad6768dbb34d5f7591e16b97"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["mta_sts_txt"]
  id = "${local.cloudflare.mdekort_zone_id}/d9299b1f3453268fe7ca78d0079c94c2"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_pages_domain.mta_sts[0]
  id = "${local.cloudflare.cloudflare_account_id}/${local.mta_sts_project}/mta-sts.mdekort.nl"
}

# imap./smtp. point at the home network (Postfix and Dovecot on compute-1);
# adopted from tf-cloudflare, which dropped them with `removed { destroy = false }`.
resource "cloudflare_dns_record" "client_access" {
  for_each = {
    imap_a    = { name = "imap", type = "A", content = local.cloudflare.home_ipv4 }
    imap_aaaa = { name = "imap", type = "AAAA", content = local.cloudflare.compute1_ipv6 }
    smtp_a    = { name = "smtp", type = "A", content = local.cloudflare.home_ipv4 }
    smtp_aaaa = { name = "smtp", type = "AAAA", content = local.cloudflare.compute1_ipv6 }
  }

  zone_id = local.cloudflare.mdekort_zone_id
  name    = each.value.name
  type    = each.value.type
  content = each.value.content
  ttl     = 300
  proxied = false

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

import {
  to = cloudflare_dns_record.client_access["imap_a"]
  id = "${local.cloudflare.mdekort_zone_id}/5645bc36c81f815752c93ba706a7ccfd"
}

import {
  to = cloudflare_dns_record.client_access["imap_aaaa"]
  id = "${local.cloudflare.mdekort_zone_id}/be59d385b7e60ab6a01b7ffcd847be8b"
}

import {
  to = cloudflare_dns_record.client_access["smtp_a"]
  id = "${local.cloudflare.mdekort_zone_id}/807f2bb890800bc9c9efff183dbc6f62"
}

import {
  to = cloudflare_dns_record.client_access["smtp_aaaa"]
  id = "${local.cloudflare.mdekort_zone_id}/7cb5eabc2398c6f4c66d55301236c587"
}
