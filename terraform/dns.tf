resource "cloudflare_dns_record" "melvyn_dev_ses_verification" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "_amazonses"
  type    = "TXT"
  ttl     = 300
  content = "\"${aws_ses_domain_identity.melvyn_dev.verification_token}\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_ses_dkim" {
  count = 3

  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "${aws_ses_domain_dkim.melvyn_dev.dkim_tokens[count.index]}._domainkey"
  type    = "CNAME"
  ttl     = 300
  proxied = false
  content = "${aws_ses_domain_dkim.melvyn_dev.dkim_tokens[count.index]}.dkim.amazonses.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_ses_verification" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "_amazonses"
  type    = "TXT"
  ttl     = 300
  content = "\"${aws_ses_domain_identity.dekort_dev.verification_token}\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_ses_dkim" {
  count = 3

  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "${aws_ses_domain_dkim.dekort_dev.dkim_tokens[count.index]}._domainkey"
  type    = "CNAME"
  ttl     = 300
  proxied = false
  content = "${aws_ses_domain_dkim.dekort_dev.dkim_tokens[count.index]}.dkim.amazonses.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name     = "@"
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "inbound-smtp.eu-west-1.amazonaws.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name     = "@"
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "inbound-smtp.eu-west-1.amazonaws.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dmarc_ses_verification" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "_amazonses.dmarc"
  type    = "TXT"
  ttl     = 300
  content = "\"${aws_ses_domain_identity.dmarc.verification_token}\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dmarc_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name     = "dmarc"
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "inbound-smtp.eu-west-1.amazonaws.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_spf" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "@"
  type    = "TXT"
  ttl     = 300
  content = "\"v=spf1 include:amazonses.com ~all\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_spf" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "@"
  type    = "TXT"
  ttl     = 300
  content = "\"v=spf1 include:amazonses.com ~all\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_dmarc" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "_dmarc"
  type    = "TXT"
  ttl     = 300
  content = "\"v=DMARC1;p=reject;rua=mailto:dmarc@dmarc.mdekort.nl;ruf=mailto:dmarc@dmarc.mdekort.nl;fo=1\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_dmarc" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "_dmarc"
  type    = "TXT"
  ttl     = 300
  content = "\"v=DMARC1;p=reject;rua=mailto:dmarc@dmarc.mdekort.nl;ruf=mailto:dmarc@dmarc.mdekort.nl;fo=1\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_dmarc_report_auth" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "melvyn.dev._report._dmarc"
  type    = "TXT"
  ttl     = 300
  content = "\"v=DMARC1\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_dmarc_report_auth" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "dekort.dev._report._dmarc"
  type    = "TXT"
  ttl     = 300
  content = "\"v=DMARC1\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_dkim_policy" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "_domainkey"
  type    = "TXT"
  ttl     = 300
  content = "\"o=-\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_dkim_policy" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "_domainkey"
  type    = "TXT"
  ttl     = 300
  content = "\"o=-\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_bimi" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "default._bimi"
  type    = "TXT"
  ttl     = 300
  content = "\"v=BIMI1;l=https://mta-sts.mdekort.nl/bimi-melvyn-dev.svg;a=\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_bimi" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "default._bimi"
  type    = "TXT"
  ttl     = 300
  content = "\"v=BIMI1;l=https://mta-sts.mdekort.nl/bimi-dekort-dev.svg;a=\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "aws_ses_domain_mail_from" "melvyn_dev" {
  domain           = aws_ses_domain_identity.melvyn_dev.domain
  mail_from_domain = "mail.melvyn.dev"
}

resource "aws_ses_domain_mail_from" "dekort_dev" {
  domain           = aws_ses_domain_identity.dekort_dev.domain
  mail_from_domain = "mail.dekort.dev"
}

resource "cloudflare_dns_record" "melvyn_dev_mail_from_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name     = "mail"
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "feedback-smtp.eu-west-1.amazonses.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_mail_from_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name     = "mail"
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "feedback-smtp.eu-west-1.amazonses.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_mail_from_spf" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "mail"
  type    = "TXT"
  ttl     = 300
  content = "\"v=spf1 include:amazonses.com -all\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_mail_from_spf" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "mail"
  type    = "TXT"
  ttl     = 300
  content = "\"v=spf1 include:amazonses.com -all\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_pages_domain" "melvyn_dev_mta_sts" {
  account_id   = data.terraform_remote_state.tf_cloudflare.outputs.cloudflare_account_id
  project_name = "mta-sts-mdekort-nl"
  name         = "mta-sts.melvyn.dev"
}

resource "cloudflare_pages_domain" "dekort_dev_mta_sts" {
  account_id   = data.terraform_remote_state.tf_cloudflare.outputs.cloudflare_account_id
  project_name = "mta-sts-mdekort-nl"
  name         = "mta-sts.dekort.dev"
}

resource "cloudflare_dns_record" "melvyn_dev_mta_sts_cname" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "mta-sts"
  type    = "CNAME"
  ttl     = 1
  proxied = false
  content = "mta-sts-mdekort-nl.pages.dev"
}

resource "cloudflare_dns_record" "dekort_dev_mta_sts_cname" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "mta-sts"
  type    = "CNAME"
  ttl     = 1
  proxied = false
  content = "mta-sts-mdekort-nl.pages.dev"
}

resource "cloudflare_dns_record" "melvyn_dev_mta_sts_txt" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "_mta-sts"
  type    = "TXT"
  ttl     = 300
  content = "\"v=STSv1; id=20261221001;\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_mta_sts_txt" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "_mta-sts"
  type    = "TXT"
  ttl     = 300
  content = "\"v=STSv1; id=20261221001;\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "melvyn_dev_tls_rpt" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.melvyn_dev_zone_id
  name    = "_smtp._tls"
  type    = "TXT"
  ttl     = 300
  content = "\"v=TLSRPTv1; rua=mailto:tlsrpt@dmarc.mdekort.nl;\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dekort_dev_tls_rpt" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.dekort_dev_zone_id
  name    = "_smtp._tls"
  type    = "TXT"
  ttl     = 300
  content = "\"v=TLSRPTv1; rua=mailto:tlsrpt@dmarc.mdekort.nl;\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "mdekort_nl_dmarc" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "_dmarc"
  type    = "TXT"
  ttl     = 300
  content = "\"v=DMARC1;p=reject;rua=mailto:dmarc@dmarc.mdekort.nl;ruf=mailto:dmarc@dmarc.mdekort.nl;fo=1\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "mdekort_nl_dkim_policy" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "_domainkey"
  type    = "TXT"
  ttl     = 300
  content = "\"o=-\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "mdekort_nl_bimi" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "default._bimi"
  type    = "TXT"
  ttl     = 300
  content = "\"v=BIMI1;l=https://mta-sts.mdekort.nl/bimi-mdekort-nl.svg;a=\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "mdekort_nl_tls_rpt" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "_smtp._tls"
  type    = "TXT"
  ttl     = 300
  content = "\"v=TLSRPTv1; rua=mailto:tlsrpt@dmarc.mdekort.nl;\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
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
