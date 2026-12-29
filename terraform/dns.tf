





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
