terraform {
  required_version = "~> 1.10"
  required_providers {
    tailscale = {
      source  = "tailscale/tailscale"
      version = "~> 0.21.1"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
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

data "cloudflare_zone" "zone" {
  name = var.domain
}

resource "cloudflare_record" "ns_records" {
  for_each = local.authoritative_nameservers
  zone_id  = data.cloudflare_zone.zone.id
  name     = join(".", [var.domain_prefix, var.domain])
  content = join(".", [
    each.key,
    var.domain_prefix,
    var.domain
  ])
  type = "NS"
}

resource "cloudflare_record" "a_records" {
  for_each = local.authoritative_nameservers
  zone_id  = data.cloudflare_zone.zone.id
  name = join(".", [
    each.key,
    var.domain_prefix,
    var.domain
  ])
  content = each.value.addresses[0]
  type    = "A"
  proxied = false
}

resource "cloudflare_record" "aaaa_records" {
  for_each = local.authoritative_nameservers
  zone_id  = data.cloudflare_zone.zone.id
  name = join(".", [
    each.key,
    var.domain_prefix,
    var.domain
  ])
  content = each.value.addresses[1]
  type    = "AAAA"
  proxied = false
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
