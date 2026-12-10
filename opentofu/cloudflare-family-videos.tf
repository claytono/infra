# Family home videos: an Immich album share served by immich-public-proxy
# (kubernetes/immich/public-proxy.yaml) through the homelab tunnel, behind
# Cloudflare Access with one-time PIN login. The allowlist is the
# "Immich Family Videos" item in 1Password, which keeps addresses out of git.
# The site's root redirects to the album's share link
# (opentofu/modules/dns/oneill.tf).

locals {
  family_videos_hostname = "home-videos.oneill.net"
}

resource "cloudflare_dns_record" "tunnel_family_videos" {
  zone_id = module.dns.cloudflare_oneill_net_zone_id
  name    = local.family_videos_hostname
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.homelab.id}.cfargotunnel.com"
  proxied = true
  ttl     = 1
}

resource "cloudflare_zero_trust_access_policy" "family_videos_allow_emails" {
  account_id       = local.cloudflare_account_id
  name             = "Allow family video viewers"
  decision         = "allow"
  session_duration = "720h" # Overrides the application's; policy default is 24h

  include = [for email in local.family_videos_access_emails : {
    email = { email = email }
  }]
}

resource "cloudflare_zero_trust_access_application" "family_videos" {
  account_id       = local.cloudflare_account_id
  name             = "Family videos"
  domain           = local.family_videos_hostname
  type             = "self_hosted"
  session_duration = "720h"

  policies = [{
    id         = cloudflare_zero_trust_access_policy.family_videos_allow_emails.id
    precedence = 1
  }]
}
