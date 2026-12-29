# Cloudflare Email Routing for mdekort.nl: each family address forwards to that
# person's Gmail account, and the catch-all goes to Melvyn. This is the live
# inbound path while var.mdekort_inbound is "cloudflare" (until the cutover).
# Adopted from email-infra by import (PR #49). The destination addresses are kept
# whatever the variable says, because a recreated one has to be verified again
# by its owner; only the rules and the catch-all go away when it is "ses".
# The ids below are the live ones, kept for a manual re-import if state is lost.
locals {
  routing_members = {
    melvyn = { email = "melvyndekort@gmail.com", address_id = "d375f97e281647babd42c4ff1b2d18bb", rule_id = "02816d8da98a4c8f8c427e4579eba488" }
    karin  = { email = "karindemaertelaere84@gmail.com", address_id = "7b9217c0d44d47179927c6e4c4ea0931", rule_id = "be2d95ad81bd434b96fc306d5d349a11" }
    daan   = { email = "daandekort2012@gmail.com", address_id = "b99beb39cb6b434fa792981460ff1165", rule_id = "00001d157a0a4c3d85dcfe941ef6189a" }
    kaya   = { email = "kaya.biberovic@gmail.com", address_id = "579926c731994edba5857f0bda8dc2c3", rule_id = "5896cc68a1e14f6a9e2078439740a391" }
    nadia  = { email = "nadia.biberovic@gmail.com", address_id = "189068ace8604b5db6f78cfaf98851bf", rule_id = "097927a461b8466faeeb324e9a34334e" }
  }
}

resource "cloudflare_email_routing_address" "family" {
  for_each = local.routing_members

  account_id = local.cloudflare.cloudflare_account_id
  email      = each.value.email
}

resource "cloudflare_email_routing_rule" "family" {
  for_each = local.mdekort_cloudflare_inbound ? local.routing_members : {}

  zone_id = local.cloudflare.mdekort_zone_id
  name    = title(each.key)
  enabled = true

  matchers = [{
    type  = "literal"
    field = "to"
    value = "${each.key}@mdekort.nl"
  }]

  actions = [{
    type  = "forward"
    value = [cloudflare_email_routing_address.family[each.key].email]
  }]
}

resource "cloudflare_email_routing_catch_all" "mdekort_nl" {
  count = local.mdekort_cloudflare_inbound ? 1 : 0

  zone_id = local.cloudflare.mdekort_zone_id
  name    = "catch all"
  enabled = true

  matchers = [{
    type = "all"
  }]

  actions = [{
    type  = "forward"
    value = [cloudflare_email_routing_address.family["melvyn"].email]
  }]
}

moved {
  from = cloudflare_email_routing_catch_all.mdekort_nl
  to   = cloudflare_email_routing_catch_all.mdekort_nl[0]
}
