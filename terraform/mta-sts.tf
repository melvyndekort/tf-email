# Hosts the MTA-STS policy and BIMI logos for every mail domain; the files live
# in ../mta-sts and are published by .github/workflows/mta-sts.yml. The custom
# domains are attached per domain in modules/email_domain.
resource "cloudflare_pages_project" "mta_sts" {
  account_id        = local.cloudflare.cloudflare_account_id
  name              = local.mta_sts_project
  production_branch = "main"

  lifecycle {
    ignore_changes = [
      build_config,
      deployment_configs,
    ]
  }
}

# Adopted from email-infra, which dropped it with `removed { destroy = false }`.
import {
  to = cloudflare_pages_project.mta_sts
  id = "${local.cloudflare.cloudflare_account_id}/${local.mta_sts_project}"
}
