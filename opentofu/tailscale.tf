# Tailscale ACL policy configuration - based on upstream with added K8s tags
resource "tailscale_acl" "main" {
  acl = <<-EOT
    // Example/default ACLs for unrestricted connections.
    {
        // Declare static groups of users. Use autogroups for all users or users with a specific role.
        // "groups": {
        //   "group:example": ["alice@example.com", "bob@example.com"],
        // },

        // Define the tags which can be applied to devices and by which users.
        "tagOwners": {
            "tag:k8s-operator": [],
            "tag:k8s": ["tag:k8s-operator"],
            "tag:github-actions": [],
            "tag:github-actions-ssh": [],
            "tag:argocd": ["tag:k8s-operator"],
            "tag:semaphore": ["tag:k8s-operator"],
            "tag:flux": ["autogroup:admin"],
            "tag:restic": ["tag:k8s-operator"],
            "tag:healthchecks": ["tag:k8s-operator"],
            "tag:netdata": ["tag:k8s-operator"],
            "tag:loki-push": ["tag:k8s-operator"],
            "tag:byparr": ["tag:k8s-operator"],
            "tag:camofox": ["tag:k8s-operator"],
            "tag:felix": ["tag:k8s-operator"],
            "tag:ollama": ["tag:k8s-operator"],
            "tag:pulshealth": ["tag:k8s-operator"],
        },

        // Define access control lists for users, groups, autogroups, tags,
        // Tailscale IP addresses, users, tags, and subnet ranges.
        "acls": [
            // Allow users to access their own devices and general internet
            {
                "action": "accept",
                "src":    ["autogroup:member"],
                "dst":    ["*:*"],
            },

            // Allow flux to reach other hosts via SSH only
            {
                "action": "accept",
                "src":    ["tag:flux"],
                "proto":  "tcp",
                "dst":    ["*:22"],
            },

            // Allow flux to reach restic rest-server for backups
            {
                "action": "accept",
                "src":    ["tag:flux"],
                "proto":  "tcp",
                "dst":    ["tag:restic:443"],
            },

            // Allow flux to reach healthchecks for ping notifications
            {
                "action": "accept",
                "src":    ["tag:flux"],
                "proto":  "tcp",
                "dst":    ["tag:healthchecks:443"],
            },

            // Allow flux to reach netdata parent for metrics streaming
            {
                "action": "accept",
                "src":    ["tag:flux"],
                "proto":  "tcp",
                "dst":    ["tag:netdata:19999"],
            },

            // Allow flux to push its logs to Loki
            {
                "action": "accept",
                "src":    ["tag:flux"],
                "proto":  "tcp",
                "dst":    ["tag:loki-push:443"],
            },

            // Allow GitHub Actions to reach ArgoCD and Semaphore
            {
                "action": "accept",
                "src":    ["tag:github-actions"],
                "proto":  "tcp",
                "dst":    ["tag:argocd:443", "tag:semaphore:443"],
            },

            // Allow k8s operator to manage k8s nodes
            {
                "action": "accept",
                "src":    ["tag:k8s-operator"],
                "dst":    ["tag:k8s:*"],
            },

            // Allow Kubernetes egress proxies to scrape xtal node_exporter
            {
                "action": "accept",
                "src":    ["tag:k8s"],
                "proto":  "tcp",
                "dst":    ["claytono@github:9100"],
            },

            // Allow Kubernetes egress proxies to reach hajnal's CrispASR
            // (8090) and mlx-serve (11234)
            {
                "action": "accept",
                "src":    ["tag:k8s"],
                "proto":  "tcp",
                "dst":    ["claytono@github:8090,11234"],
            },

            // Allow Kubernetes egress proxies to scrape flux node_exporter
            {
                "action": "accept",
                "src":    ["tag:k8s"],
                "proto":  "tcp",
                "dst":    ["tag:flux:9100"],
            },
        ],

        // Define postures that will be applied to all rules without any specific
        // srcPosture definition.
        // "defaultSrcPosture": [
        //      "posture:anyMac",
        // ],

        // Define device posture rules requiring devices to meet
        // certain criteria to access parts of your system.
        // "postures": {
        //      // Require devices running macOS, a stable Tailscale
        //      // version and auto update enabled for Tailscale.
        //  "posture:autoUpdateMac": [
        //      "node:os == 'macos'",
        //      "node:tsReleaseTrack == 'stable'",
        //      "node:tsAutoUpdate",
        //  ],
        //      // Require devices running macOS and a stable
        //      // Tailscale version.
        //  "posture:anyMac": [
        //      "node:os == 'macos'",
        //      "node:tsReleaseTrack == 'stable'",
        //  ],
        // },

        // Define users and devices that can use Tailscale SSH.
        "ssh": [
            // Allow members to debug ephemeral GitHub Actions runners.
            {
                "action": "check",
                "src":    ["autogroup:member"],
                "dst":    ["tag:github-actions-ssh"],
                "users":  ["autogroup:nonroot"],
            },

            // Allow all users to SSH into their own devices in check mode.
            // Comment this section out if you want to define specific restrictions.
            {
                "action": "check",
                "src":    ["autogroup:member"],
                "dst":    ["autogroup:self"],
                "users":  ["autogroup:nonroot", "root"],
            },
        ],

        "nodeAttrs": [],

        // Test access rules every time they're saved.
        // "tests": [
        //   {
        //       "src": "alice@example.com",
        //       "accept": ["tag:example"],
        //       "deny": ["100.101.102.103:443"],
        //   },
        // ],
    }
  EOT
}

# Create OAuth client for Tailscale Kubernetes operator
resource "tailscale_oauth_client" "k8s_operator" {
  description = "tailscale-operator"
  scopes      = ["devices:core", "auth_keys"]
  tags        = ["tag:k8s-operator", "tag:semaphore"]
}

# Create OAuth client for GitHub Actions (ephemeral nodes)
resource "tailscale_oauth_client" "github_actions" {
  description = "github-actions"
  scopes      = ["auth_keys"]
  tags        = ["tag:github-actions"]
}

# Create OAuth client for GitHub Actions SSH debugging (ephemeral nodes)
resource "tailscale_oauth_client" "github_actions_ssh" {
  description = "github-actions-ssh"
  scopes      = ["auth_keys"]
  tags        = ["tag:github-actions-ssh"]

  depends_on = [tailscale_acl.main]
}

# Store operator OAuth credentials in 1Password
resource "onepassword_item" "tailscale_operator" {
  vault    = data.onepassword_vault.infra.uuid
  title    = "tailscale-operator"
  category = "login"

  note_value = "Tailscale OAuth client for Kubernetes operator. Managed by OpenTofu - do not edit manually."

  section {
    label = "OAuth Credentials"

    field {
      label = "client_id"
      type  = "STRING"
      value = tailscale_oauth_client.k8s_operator.id
    }

    field {
      label = "client_secret"
      type  = "CONCEALED"
      value = tailscale_oauth_client.k8s_operator.key
    }
  }
}

# Store GitHub Actions OAuth credentials in 1Password
resource "onepassword_item" "tailscale_github_actions" {
  vault    = data.onepassword_vault.infra.uuid
  title    = "tailscale-github-actions"
  category = "login"

  note_value = "Tailscale OAuth client for GitHub Actions. Managed by OpenTofu - do not edit manually."

  section {
    label = "OAuth Credentials"

    field {
      label = "client_id"
      type  = "STRING"
      value = tailscale_oauth_client.github_actions.id
    }

    field {
      label = "client_secret"
      type  = "CONCEALED"
      value = tailscale_oauth_client.github_actions.key
    }
  }
}

# Store GitHub Actions SSH debug OAuth credentials in 1Password
resource "onepassword_item" "tailscale_github_actions_ssh" {
  vault    = data.onepassword_vault.infra.uuid
  title    = "tailscale-github-actions-ssh"
  category = "login"

  note_value = "Tailscale OAuth client for GitHub Actions SSH debugging. Managed by OpenTofu - do not edit manually."

  section {
    label = "OAuth Credentials"

    field {
      label = "client_id"
      type  = "STRING"
      value = tailscale_oauth_client.github_actions_ssh.id
    }

    field {
      label = "client_secret"
      type  = "CONCEALED"
      value = tailscale_oauth_client.github_actions_ssh.key
    }
  }
}

# DNS Configuration
# Consolidated DNS configuration using tailscale_dns_configuration resource.
# This replaces the individual tailscale_dns_split_nameservers resources and allows
# us to set use_with_exit_node parameter for split DNS nameservers.
#
# Split DNS configuration:
# 1. k.oneill.net → Cloudflare authoritative NS (for Kubernetes ingresses)
#    - Direct resolution avoids backhauling to UDMP when traveling
# 2. oneill.net → UDMP via LAN IP (for infrastructure hosts and local services)
#    - Includes local-only records not in Cloudflare
#    - Remains reachable through infra1 if Tailscale is unavailable on the UDMP

data "dns_a_record_set" "cloudflare_oneill_net_ns" {
  for_each = local.cloudflare_oneill_net_nameserver_slots
  host     = each.value
}

locals {
  # Tailscale provider v0.29.x validates the nested split_dns.nameservers block
  # count before data sources resolve. Keep these slot keys static so validate
  # can see two blocks, while still deriving nameserver hosts/IPs from Cloudflare.
  cloudflare_oneill_net_nameserver_slots = {
    ns0 = module.dns.cloudflare_oneill_net_nameservers[0]
    ns1 = module.dns.cloudflare_oneill_net_nameservers[1]
  }
}

resource "tailscale_dns_configuration" "main" {
  lifecycle {
    precondition {
      condition     = length(module.dns.cloudflare_oneill_net_nameservers) == 2
      error_message = "oneill.net must have exactly two Cloudflare nameservers for the static split-DNS slots."
    }
  }

  # Enable MagicDNS for *.ts.net resolution
  magic_dns = true

  # Use configured nameservers for external resolution
  override_local_dns = true

  # Global fallback nameserver for queries not matched by split DNS
  nameservers {
    address            = "1.1.1.1"
    use_with_exit_node = true
  }

  # Split DNS for k.oneill.net subdomain (Kubernetes ingresses)
  #
  # Routes queries directly to Cloudflare authoritative nameservers rather than
  # backhauling to the UDMP. Without this entry, Tailscale's longest-suffix
  # matching would route *.k.oneill.net queries to the UDMP via the oneill.net
  # entry. Unlike oneill.net (which needs the UDMP for local-only records not
  # in Cloudflare), all k.oneill.net records are in Cloudflare and can be
  # resolved directly — avoiding unnecessary backhaul when traveling.
  dynamic "split_dns" {
    for_each = [1]
    content {
      domain = "k.oneill.net"

      dynamic "nameservers" {
        for_each = local.cloudflare_oneill_net_nameserver_slots
        content {
          address            = data.dns_a_record_set.cloudflare_oneill_net_ns[nameservers.key].addrs[0]
          use_with_exit_node = true
        }
      }
    }
  }

  # Split DNS for oneill.net parent domain (infrastructure hosts + local services)
  # Uses the router's LAN IP so infra1 can provide a backup subnet route when
  # Tailscale is unavailable on the UDMP after a UniFi OS upgrade.
  split_dns {
    domain = "oneill.net"
    nameservers {
      address            = "172.19.74.1"
      use_with_exit_node = true
    }
  }
}
