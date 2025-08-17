terraform {
  required_version = "~> 1.10"
  required_providers {
    tailscale = {
      source  = "tailscale/tailscale"
      version = "~> 0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5"
    }
  }
}

data "tailscale_devices" "all_devices" {}

locals {
  tmp_auth = [
    for device in data.tailscale_devices.all_devices.devices :
    device if contains(device.tags, "tag:authoritative")
  ]
  authoritative_nameservers = {
    for v in local.tmp_auth :
    v.hostname => v
  }
  recursive_nameservers = [
    for device in data.tailscale_devices.all_devices.devices :
    device if contains(device.tags, "tag:recursive")
  ]
}

data "cloudflare_zones" "zone" {
  name = var.domain
}

resource "cloudflare_dns_record" "ns_records" {
  for_each = local.authoritative_nameservers
  zone_id  = data.cloudflare_zones.zone.result[0].id
  name     = join(".", [var.domain_prefix, var.domain])
  content = join(".", [
    each.key,
    var.domain_prefix,
    var.domain
  ])
  type = "NS"
  ttl  = "3600"
}

resource "cloudflare_dns_record" "a_records" {
  for_each = local.authoritative_nameservers
  zone_id  = data.cloudflare_zones.zone.result[0].id
  name = join(".", [
    each.key,
    var.domain_prefix,
    var.domain
  ])
  content = each.value.addresses[0]
  type    = "A"
  proxied = false
  ttl     = "3600"
}

resource "cloudflare_dns_record" "aaaa_records" {
  for_each = local.authoritative_nameservers
  zone_id  = data.cloudflare_zones.zone.result[0].id
  name = join(".", [
    each.key,
    var.domain_prefix,
    var.domain
  ])
  content = each.value.addresses[1]
  type    = "AAAA"
  proxied = false
  ttl     = "3600"
}

resource "tailscale_dns_nameservers" "tailscale_nameservers" {
  nameservers = flatten(
    local.recursive_nameservers[*].addresses
  )
}

resource "tailscale_dns_search_paths" "search_paths" {
  search_paths = [
    join(".", [var.domain_prefix, var.domain])
  ]
}

resource "tailscale_dns_preferences" "preferences" {
  magic_dns = false
}
