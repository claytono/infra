# Cloudflare zone for oneill.net
resource "cloudflare_zone" "oneill_net" {
  account = {
    id = var.cloudflare_account_id
  }
  name = "oneill.net"
}

# Redirect-only domains: proxied placeholder so Cloudflare redirect rules
# apply at the edge. 192.0.2.1 is RFC 5737 (documentation/example use) —
# Cloudflare intercepts before reaching it.
resource "cloudflare_dns_record" "oneill_a" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "oneill.net"
  type    = "A"
  content = "192.0.2.1"
  proxied = true
  ttl     = 1
}

resource "cloudflare_dns_record" "www" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "www.oneill.net"
  type    = "A"
  content = "192.0.2.1"
  proxied = true
  ttl     = 1
}

# Redirect-only name for Seerr at request.oneill.net (oneill_redirects)
resource "cloudflare_dns_record" "requests" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "requests.oneill.net"
  type    = "A"
  content = "192.0.2.1"
  proxied = true
  ttl     = 1
}

# MX records (one resource per server)
resource "cloudflare_dns_record" "oneill_mx1" {
  zone_id  = cloudflare_zone.oneill_net.id
  name     = "oneill.net"
  type     = "MX"
  content  = "mx-1.pobox.com"
  priority = 10
  ttl      = 86400
}

resource "cloudflare_dns_record" "oneill_mx2" {
  zone_id  = cloudflare_zone.oneill_net.id
  name     = "oneill.net"
  type     = "MX"
  content  = "mx-2.pobox.com"
  priority = 10
  ttl      = 86400
}

resource "cloudflare_dns_record" "oneill_mx3" {
  zone_id  = cloudflare_zone.oneill_net.id
  name     = "oneill.net"
  type     = "MX"
  content  = "mx-3.pobox.com"
  priority = 10
  ttl      = 86400
}

# SPF TXT record
resource "cloudflare_dns_record" "oneill_spf" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "oneill.net"
  type    = "TXT"
  content = "\"v=spf1 include:_spf.google.com include:spf.messagingengine.com ~all\""
  ttl     = 3600
}

# DKIM CNAMEs (Fastmail)
resource "cloudflare_dns_record" "dkim_fm1" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "fm1._domainkey.oneill.net"
  type    = "CNAME"
  content = "fm1.oneill.net.dkim.fmhosted.com"
  ttl     = 3600
}

resource "cloudflare_dns_record" "dkim_fm2" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "fm2._domainkey.oneill.net"
  type    = "CNAME"
  content = "fm2.oneill.net.dkim.fmhosted.com"
  ttl     = 3600
}

resource "cloudflare_dns_record" "dkim_fm3" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "fm3._domainkey.oneill.net"
  type    = "CNAME"
  content = "fm3.oneill.net.dkim.fmhosted.com"
  ttl     = 3600
}

# DMARC in monitoring mode. Cloudflare DMARC Management collects the
# aggregate reports; move to p=quarantine once they show only
# Fastmail-signed mail.
resource "cloudflare_dns_record" "oneill_dmarc" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "_dmarc.oneill.net"
  type    = "TXT"
  content = "\"v=DMARC1; p=none; rua=mailto:d84449910c83452eaebff2c0b0b67aa4@dmarc-reports.cloudflare.net;\""
  # Auto, as DMARC Management set it when it added the rua address.
  ttl = 1
}

# Bluesky AT Protocol verification
resource "cloudflare_dns_record" "atproto" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "_atproto.oneill.net"
  type    = "TXT"
  content = "\"did=did:plc:cvvzqrdxxordkaboxirrerb3\""
  ttl     = 1
}

# Cloudflare Pages custom domain
resource "cloudflare_dns_record" "clayton" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "clayton.oneill.net"
  type    = "CNAME"
  content = "oneill-website.pages.dev"
  proxied = true
  ttl     = 1
}

# TXT record for Proxmox auto-installer URL discovery
# The installer looks up proxmox-auto-installer.{search domain}
resource "cloudflare_dns_record" "proxmox_auto_installer" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "proxmox-auto-installer.oneill.net"
  type    = "TXT"
  content = "\"https://os-install.oneill.net/answer\""
  ttl     = 1
}

# Router A record
resource "cloudflare_dns_record" "router" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "router.oneill.net"
  type    = "A"
  content = "172.19.74.1"
  ttl     = 3600
}

# Static service IPs that are not DHCP-backed infrastructure hosts.
resource "cloudflare_dns_record" "bambuddy_printer" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "bambuddy-printer.oneill.net"
  type    = "A"
  content = "172.19.74.29"
  ttl     = 1
}

resource "cloudflare_dns_record" "qbittorrent_lan" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "qbittorrent-lan.oneill.net"
  type    = "A"
  content = "172.19.74.22"
  ttl     = 1
}

resource "cloudflare_dns_record" "qbittorrent_lan_v6" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "qbittorrent-lan.oneill.net"
  type    = "AAAA"
  content = "${var.infrastructure_ipv6_prefix}::74:22"
  ttl     = 1
}

# Infrastructure hosts - automatically synced with UniFi DHCP reservations
# Host definitions are in ../../locals.tf (infrastructure_hosts) and shared
# with unifi_user resources to ensure DNS and DHCP stay automatically in sync.
# Only creates records for hosts with public_dns=true (defaults to true)
resource "cloudflare_dns_record" "cf_infrastructure_hosts" {
  for_each = { for k, v in var.infrastructure_hosts : k => v if v.public_dns }
  zone_id  = cloudflare_zone.oneill_net.id
  name     = each.value.hostname
  type     = "A"
  content  = each.value.ip
  ttl      = 1
}

# Infrastructure hosts - AAAA records (IPv6-enabled hosts only)
resource "cloudflare_dns_record" "cf_infrastructure_hosts_aaaa" {
  for_each = {
    for k, v in var.infrastructure_hosts : k => v
    if v.public_dns && v.enable_ipv6
  }
  zone_id = cloudflare_zone.oneill_net.id
  name    = each.value.hostname
  type    = "AAAA"
  content = format("%s::74:%s", var.infrastructure_ipv6_prefix, split(".", each.value.ip)[3])
  ttl     = 1
}

# Service CNAMEs for infra1 services
resource "cloudflare_dns_record" "nut" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "nut.oneill.net"
  type    = "CNAME"
  content = "infra1.oneill.net"
  ttl     = 1
}

resource "cloudflare_dns_record" "os_install" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "os-install.oneill.net"
  type    = "CNAME"
  content = "infra1.oneill.net"
  ttl     = 1
}

resource "cloudflare_dns_record" "pve" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "pve.oneill.net"
  type    = "CNAME"
  content = "infra1.oneill.net"
  ttl     = 1
}

# Service CNAMEs for pantrypi services
resource "cloudflare_dns_record" "zwavejs" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "zwavejs.oneill.net"
  type    = "CNAME"
  content = "pantrypi.oneill.net"
  ttl     = 1
}

resource "cloudflare_dns_record" "zigbee2mqtt" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "zigbee2mqtt.oneill.net"
  type    = "CNAME"
  content = "pantrypi.oneill.net"
  ttl     = 1
}

resource "cloudflare_dns_record" "matter" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "matter.oneill.net"
  type    = "CNAME"
  content = "pantrypi.oneill.net"
  ttl     = 1
}

resource "cloudflare_dns_record" "thread" {
  zone_id = cloudflare_zone.oneill_net.id
  name    = "thread.oneill.net"
  type    = "CNAME"
  content = "pantrypi.oneill.net"
  ttl     = 1
}

# Redirects for oneill.net hosts
resource "cloudflare_ruleset" "oneill_redirects" {
  zone_id     = cloudflare_zone.oneill_net.id
  name        = "oneill.net redirects"
  kind        = "zone"
  phase       = "http_request_dynamic_redirect"
  description = "Redirects for oneill.net hosts"
  rules = [{
    ref         = "redirect_to_clayton"
    description = "Redirect apex and www to clayton.oneill.net"
    expression  = "(http.host eq \"oneill.net\") or (http.host eq \"www.oneill.net\")"
    action      = "redirect"
    action_parameters = {
      from_value = {
        status_code           = 301
        target_url            = { expression = "concat(\"https://clayton.oneill.net\", http.request.uri.path)" }
        preserve_query_string = true
      }
    }
    }, {
    # Open the family videos album's share link (custom slug set in Immich)
    # from the site's root (opentofu/cloudflare-family-videos.tf)
    ref         = "family_videos_root"
    description = "Redirect home-videos.oneill.net root to the album share"
    expression  = "(http.host eq \"home-videos.oneill.net\" and http.request.uri.path eq \"/\")"
    action      = "redirect"
    action_parameters = {
      from_value = {
        status_code = 302
        target_url  = { value = "https://home-videos.oneill.net/s/home-videos" }
      }
    }
    }, {
    ref         = "requests_to_request"
    description = "Redirect requests.oneill.net to Seerr at request.oneill.net"
    expression  = "(http.host eq \"requests.oneill.net\")"
    action      = "redirect"
    action_parameters = {
      from_value = {
        status_code           = 301
        target_url            = { expression = "concat(\"https://request.oneill.net\", http.request.uri.path)" }
        preserve_query_string = true
      }
    }
  }]
}
