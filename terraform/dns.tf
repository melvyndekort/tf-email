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
