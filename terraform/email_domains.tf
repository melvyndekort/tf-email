locals {
  dns_groups_all = [
    "verification", "dkim", "mx", "spf", "mail_from", "mta_sts",
    "dmarc", "report_auth", "dkim_policy", "bimi", "tls_rpt",
  ]

  cloudflare = data.terraform_remote_state.tf_cloudflare.outputs

  # One entry per mail domain served by the standard inbound pipeline.
  # dns_groups lists the Cloudflare records this repo owns for the domain;
  # mdekort.nl keeps the rest in email-infra/tf-cloudflare until phase two
  # (cutover plan §4.3 and §4.4): add each group here together with an import
  # block as its records move over.
  email_domains = {
    "melvyn.dev" = {
      zone_id             = local.cloudflare.melvyn_dev_zone_id
      dns_groups          = local.dns_groups_all
      mail_from_subdomain = "mail"
      report_auth_zone_id = local.cloudflare.mdekort_zone_id
    }
    "dekort.dev" = {
      zone_id             = local.cloudflare.dekort_dev_zone_id
      dns_groups          = local.dns_groups_all
      mail_from_subdomain = "mail"
      report_auth_zone_id = local.cloudflare.mdekort_zone_id
    }
    "mdekort.nl" = {
      zone_id             = local.cloudflare.mdekort_zone_id
      dns_groups          = ["dmarc", "dkim_policy", "bimi", "tls_rpt"]
      mail_from_subdomain = null
      report_auth_zone_id = null
    }
  }
}

module "email_domain" {
  for_each = local.email_domains
  source   = "./modules/email_domain"

  domain                = each.key
  zone_id               = each.value.zone_id
  dns_groups            = each.value.dns_groups
  mail_from_subdomain   = each.value.mail_from_subdomain
  report_auth_zone_id   = each.value.report_auth_zone_id
  reporting_domain      = var.dmarc_subdomain
  cloudflare_account_id = local.cloudflare.cloudflare_account_id

  receipt_rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  mail_bucket           = aws_s3_bucket.mail.id
  mail_topic_arn        = aws_sns_topic.mail_delivery.arn
}
