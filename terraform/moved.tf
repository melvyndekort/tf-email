# One-off state moves into module.email_domain. Remove after the first apply on main.

moved {
  from = aws_ses_domain_identity.melvyn_dev
  to   = module.email_domain["melvyn.dev"].aws_ses_domain_identity.this
}

moved {
  from = aws_ses_domain_dkim.melvyn_dev
  to   = module.email_domain["melvyn.dev"].aws_ses_domain_dkim.this
}

moved {
  from = aws_ses_receipt_rule.melvyn_dev
  to   = module.email_domain["melvyn.dev"].aws_ses_receipt_rule.this
}

moved {
  from = aws_ses_domain_mail_from.melvyn_dev
  to   = module.email_domain["melvyn.dev"].aws_ses_domain_mail_from.this[0]
}

moved {
  from = cloudflare_pages_domain.melvyn_dev_mta_sts
  to   = module.email_domain["melvyn.dev"].cloudflare_pages_domain.mta_sts[0]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_ses_verification
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["verification"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_ses_dkim[0]
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["dkim-0"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_ses_dkim[1]
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["dkim-1"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_ses_dkim[2]
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["dkim-2"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_mx
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["mx"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_spf
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["spf"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_mail_from_mx
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["mail_from_mx"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_mail_from_spf
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["mail_from_spf"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_mta_sts_cname
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["mta_sts_cname"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_mta_sts_txt
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["mta_sts_txt"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_dmarc
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["dmarc"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_dmarc_report_auth
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["report_auth"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_dkim_policy
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["dkim_policy"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_bimi
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["bimi"]
}

moved {
  from = cloudflare_dns_record.melvyn_dev_tls_rpt
  to   = module.email_domain["melvyn.dev"].cloudflare_dns_record.this["tls_rpt"]
}

moved {
  from = aws_ses_domain_identity.dekort_dev
  to   = module.email_domain["dekort.dev"].aws_ses_domain_identity.this
}

moved {
  from = aws_ses_domain_dkim.dekort_dev
  to   = module.email_domain["dekort.dev"].aws_ses_domain_dkim.this
}

moved {
  from = aws_ses_receipt_rule.dekort_dev
  to   = module.email_domain["dekort.dev"].aws_ses_receipt_rule.this
}

moved {
  from = aws_ses_domain_mail_from.dekort_dev
  to   = module.email_domain["dekort.dev"].aws_ses_domain_mail_from.this[0]
}

moved {
  from = cloudflare_pages_domain.dekort_dev_mta_sts
  to   = module.email_domain["dekort.dev"].cloudflare_pages_domain.mta_sts[0]
}

moved {
  from = cloudflare_dns_record.dekort_dev_ses_verification
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["verification"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_ses_dkim[0]
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["dkim-0"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_ses_dkim[1]
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["dkim-1"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_ses_dkim[2]
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["dkim-2"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_mx
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["mx"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_spf
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["spf"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_mail_from_mx
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["mail_from_mx"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_mail_from_spf
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["mail_from_spf"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_mta_sts_cname
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["mta_sts_cname"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_mta_sts_txt
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["mta_sts_txt"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_dmarc
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["dmarc"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_dmarc_report_auth
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["report_auth"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_dkim_policy
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["dkim_policy"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_bimi
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["bimi"]
}

moved {
  from = cloudflare_dns_record.dekort_dev_tls_rpt
  to   = module.email_domain["dekort.dev"].cloudflare_dns_record.this["tls_rpt"]
}

moved {
  from = aws_ses_domain_identity.production
  to   = module.email_domain["mdekort.nl"].aws_ses_domain_identity.this
}

moved {
  from = aws_ses_domain_dkim.production
  to   = module.email_domain["mdekort.nl"].aws_ses_domain_dkim.this
}

moved {
  from = aws_ses_receipt_rule.mdekort_nl
  to   = module.email_domain["mdekort.nl"].aws_ses_receipt_rule.this
}

moved {
  from = cloudflare_dns_record.mdekort_nl_dmarc
  to   = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["dmarc"]
}

moved {
  from = cloudflare_dns_record.mdekort_nl_dkim_policy
  to   = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["dkim_policy"]
}

moved {
  from = cloudflare_dns_record.mdekort_nl_bimi
  to   = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["bimi"]
}

moved {
  from = cloudflare_dns_record.mdekort_nl_tls_rpt
  to   = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["tls_rpt"]
}
