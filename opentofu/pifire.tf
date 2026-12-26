# PiFire is served only to tailnet addresses (see ansible/host_vars/pifire.yaml),
# under a name that points at the Pi's tailnet address. The addresses come from
# Tailscale so they never need updating by hand. The host's own record, in
# locals.tf, keeps its LAN address for SSH, Ansible and node_exporter.

data "tailscale_device" "pifire" {
  name = "pifire.cow-banjo.ts.net"
}

locals {
  pifire_tailnet_ipv4 = one([for a in data.tailscale_device.pifire.addresses : a if !strcontains(a, ":")])
  pifire_tailnet_ipv6 = one([for a in data.tailscale_device.pifire.addresses : a if strcontains(a, ":")])
}

resource "cloudflare_dns_record" "pifire_tailnet_a" {
  zone_id = module.dns.cloudflare_oneill_net_zone_id
  name    = "smoker.oneill.net"
  type    = "A"
  content = local.pifire_tailnet_ipv4
  ttl     = 300
}

resource "cloudflare_dns_record" "pifire_tailnet_aaaa" {
  zone_id = module.dns.cloudflare_oneill_net_zone_id
  name    = "smoker.oneill.net"
  type    = "AAAA"
  content = local.pifire_tailnet_ipv6
  ttl     = 300
}
