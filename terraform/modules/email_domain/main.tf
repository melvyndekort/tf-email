resource "aws_ses_domain_identity" "this" {
  domain = var.domain
}

resource "aws_ses_domain_dkim" "this" {
  domain = aws_ses_domain_identity.this.domain
}

resource "aws_ses_domain_mail_from" "this" {
  count = var.mail_from_subdomain == null ? 0 : 1

  domain           = aws_ses_domain_identity.this.domain
  mail_from_domain = "${var.mail_from_subdomain}.${var.domain}"
}

# The recipients of the rules do not overlap, so their relative order does not
# matter; `after` is ignored so the rules need not be chained across instances.
resource "aws_ses_receipt_rule" "this" {
  name          = replace(var.domain, ".", "-")
  rule_set_name = var.receipt_rule_set_name
  recipients    = [var.domain]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = var.mail_bucket
    object_key_prefix = "inbound/"
    topic_arn         = var.mail_topic_arn
    position          = 1
  }

  lifecycle {
    ignore_changes = [after]
  }
}

locals {
  dkim_tokens = aws_ses_domain_dkim.this.dkim_tokens

  # Every record this module can manage, by group. Only the groups listed in
  # var.dns_groups are created. Keys are static so for_each is known at plan.
  group_records = {
    verification = {
      verification = {
        name    = "_amazonses"
        type    = "TXT"
        content = "\"${aws_ses_domain_identity.this.verification_token}\""
      }
    }

    dkim = {
      for i in range(3) : "dkim-${i}" => {
        name    = "${local.dkim_tokens[i]}._domainkey"
        type    = "CNAME"
        proxied = false
        content = "${local.dkim_tokens[i]}.dkim.amazonses.com"
      }
    }

    mx = {
      mx = {
        name     = "@"
        type     = "MX"
        priority = 10
        content  = var.mx_host
      }
    }

    spf = {
      spf = {
        name    = "@"
        type    = "TXT"
        content = "\"${var.spf}\""
      }
    }

    mail_from = {
      mail_from_mx = {
        name     = coalesce(var.mail_from_subdomain, "unused")
        type     = "MX"
        priority = 10
        content  = "feedback-smtp.eu-west-1.amazonses.com"
      }
      mail_from_spf = {
        name    = coalesce(var.mail_from_subdomain, "unused")
        type    = "TXT"
        content = "\"v=spf1 include:amazonses.com -all\""
      }
    }

    mta_sts = {
      mta_sts_cname = {
        name    = "mta-sts"
        type    = "CNAME"
        ttl     = 1
        proxied = false
        content = "${var.mta_sts_project}.pages.dev"
      }
      mta_sts_txt = {
        name    = "_mta-sts"
        type    = "TXT"
        content = "\"v=STSv1; id=${var.mta_sts_id};\""
      }
    }

    dmarc = {
      dmarc = {
        name    = "_dmarc"
        type    = "TXT"
        content = "\"v=DMARC1;p=reject;rua=mailto:dmarc@${var.reporting_domain};ruf=mailto:dmarc@${var.reporting_domain};fo=1\""
      }
    }

    report_auth = {
      report_auth = {
        zone_id = var.report_auth_zone_id
        name    = "${var.domain}._report._dmarc"
        type    = "TXT"
        content = "\"v=DMARC1\""
      }
    }

    dkim_policy = {
      dkim_policy = {
        name    = "_domainkey"
        type    = "TXT"
        content = "\"o=-\""
      }
    }

    bimi = {
      bimi = {
        name    = "default._bimi"
        type    = "TXT"
        content = "\"v=BIMI1;l=${var.bimi_base_url}/bimi-${replace(var.domain, ".", "-")}.svg;a=\""
      }
    }

    tls_rpt = {
      tls_rpt = {
        name    = "_smtp._tls"
        type    = "TXT"
        content = "\"v=TLSRPTv1; rua=mailto:tlsrpt@${var.reporting_domain};\""
      }
    }
  }

  records = merge([for group in sort(tolist(var.dns_groups)) : local.group_records[group]]...)
}

resource "cloudflare_dns_record" "this" {
  for_each = local.records

  zone_id  = try(each.value.zone_id, var.zone_id)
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
  project_name = var.mta_sts_project
  name         = "mta-sts.${var.domain}"
}
