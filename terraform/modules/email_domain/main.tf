locals {
  reporting_domain = "dmarc.mdekort.nl"
  mta_sts_project  = "mta-sts-mdekort-nl"
  dkim_tokens      = aws_ses_domain_dkim.this.dkim_tokens

  # Every record by group; only the groups in var.dns_groups are created.
  # Keys are static so for_each is known at plan time.
  group_records = {
    verification = {
      verification = { name = "_amazonses", type = "TXT", content = "\"${aws_ses_domain_identity.this.verification_token}\"" }
    }
    dkim = {
      for i in range(3) : "dkim-${i}" => {
        name    = "${local.dkim_tokens[i]}._domainkey", type = "CNAME", proxied = false
        content = "${local.dkim_tokens[i]}.dkim.amazonses.com"
      }
    }
    mx = {
      mx = { name = "@", type = "MX", priority = 10, content = "inbound-smtp.eu-west-1.amazonaws.com" }
    }
    spf = {
      spf = { name = "@", type = "TXT", content = "\"v=spf1 include:amazonses.com ~all\"" }
    }
    mail_from = {
      mail_from_mx  = { name = "bounce", type = "MX", priority = 10, content = "feedback-smtp.eu-west-1.amazonses.com" }
      mail_from_spf = { name = "bounce", type = "TXT", content = "\"v=spf1 include:amazonses.com -all\"" }
    }
    mta_sts = {
      mta_sts_cname = { name = "mta-sts", type = "CNAME", ttl = 1, proxied = false, content = "${local.mta_sts_project}.pages.dev" }
      mta_sts_txt   = { name = "_mta-sts", type = "TXT", content = "\"v=STSv1; id=20261221001;\"" }
    }
    dmarc = {
      dmarc = { name = "_dmarc", type = "TXT", content = "\"v=DMARC1;p=reject;rua=mailto:dmarc@${local.reporting_domain};ruf=mailto:dmarc@${local.reporting_domain};fo=1\"" }
    }
    dkim_policy = {
      dkim_policy = { name = "_domainkey", type = "TXT", content = "\"o=-\"" }
    }
    bimi = {
      bimi = { name = "default._bimi", type = "TXT", content = "\"v=BIMI1;l=https://mta-sts.mdekort.nl/bimi-${replace(var.domain, ".", "-")}.svg;a=\"" }
    }
    tls_rpt = {
      tls_rpt = { name = "_smtp._tls", type = "TXT", content = "\"v=TLSRPTv1; rua=mailto:tlsrpt@${local.reporting_domain};\"" }
    }
  }

  records = merge([for group in var.dns_groups : local.group_records[group]]...)
}

resource "aws_ses_domain_identity" "this" {
  domain = var.domain
}

resource "aws_ses_domain_dkim" "this" {
  domain = aws_ses_domain_identity.this.domain
}

resource "aws_ses_domain_mail_from" "this" {
  count = contains(var.dns_groups, "mail_from") ? 1 : 0

  domain           = aws_ses_domain_identity.this.domain
  mail_from_domain = "bounce.${var.domain}"
}

resource "cloudflare_dns_record" "this" {
  for_each = local.records

  zone_id  = var.zone_id
  name     = each.value.name
  type     = each.value.type
  content  = each.value.content
  ttl      = try(each.value.ttl, 300)
  proxied  = try(each.value.proxied, null)
  priority = try(each.value.priority, null)

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_pages_domain" "mta_sts" {
  count = contains(var.dns_groups, "mta_sts") ? 1 : 0

  account_id   = var.cloudflare_account_id
  project_name = local.mta_sts_project
  name         = "mta-sts.${var.domain}"
}
