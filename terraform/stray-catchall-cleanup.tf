# TEMPORARY, import-then-remove: a catch-all Email Routing rule for mdekort.nl
# was left behind on the Cloudflare side (source "api", not Terraform-managed)
# after email-routing.tf was deleted (forwarding everything to
# melvyndekort@gmail.com). mdekort.nl's MX no longer points at Cloudflare, so
# the rule has no live effect, but it's a stray leftover from the old routing
# setup. Importing it here so the next PR can delete it cleanly through
# Terraform instead of by hand in the dashboard.
resource "cloudflare_email_routing_catch_all" "stray_cleanup" {
  zone_id = local.cloudflare.mdekort_zone_id
  name    = "catch all"
  enabled = true

  matchers = [{
    type = "all"
  }]

  actions = [{
    type  = "forward"
    value = ["melvyndekort@gmail.com"]
  }]
}

import {
  to = cloudflare_email_routing_catch_all.stray_cleanup
  id = "${local.cloudflare.mdekort_zone_id}/32511f9367f34369994f8a0510dc0073"
}
