# Cloudflare Email Routing for mdekort.nl: each family address forwards to that
# person's Gmail account, and the catch-all goes to Melvyn. This is the live
# inbound path while the SES/Postfix pipeline for mdekort.nl stays dormant.
# Adopted from email-infra, which dropped the resources with
# `removed { destroy = false }`; the ids are the live ones. Import, never
# recreate: a recreated destination address has to be verified again by its owner.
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
  for_each = local.routing_members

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

import {
  for_each = local.routing_members

  to = cloudflare_email_routing_address.family[each.key]
  id = "${local.cloudflare.cloudflare_account_id}/${each.value.address_id}"
}

import {
  for_each = local.routing_members

  to = cloudflare_email_routing_rule.family[each.key]
  id = "${local.cloudflare.mdekort_zone_id}/${each.value.rule_id}"
}

import {
  to = cloudflare_email_routing_catch_all.mdekort_nl
  id = local.cloudflare.mdekort_zone_id
}

# Inbound MX and SPF for mdekort.nl (module group `mx`/`spf`), adopted from email-infra.
import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["mx_route1"]
  id = "${local.cloudflare.mdekort_zone_id}/f1f3d1623b0fcbcd4006014d6d272f8f"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["mx_route2"]
  id = "${local.cloudflare.mdekort_zone_id}/bd6634d6544f7d8a1146d2c11924e790"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["mx_route3"]
  id = "${local.cloudflare.mdekort_zone_id}/6a14ee4e44f6b51520e3fc22fefbdd51"
}

import {
  to = module.email_domain["mdekort.nl"].cloudflare_dns_record.this["spf"]
  id = "${local.cloudflare.mdekort_zone_id}/b1b00c07ddc8e1a09158baf529156a7e"
}
