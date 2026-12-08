# Push-only basic-auth credential for host log shipping to Loki.
#
# Every Ansible host's syslog-ng posts to https://loki.k.oneill.net/loki/api/v1/push
# with this user. The Traefik route for that path accepts only this user
# (kubernetes/loki/ingress-push.yaml); queries stay behind the admin user.
# Ansible holds a vaulted copy of the password (ansible/group_vars/all/loki.yaml).

resource "random_password" "loki_push" {
  length  = 32
  special = false
}

resource "onepassword_item" "loki_push" {
  vault      = data.onepassword_vault.infra.uuid
  title      = "loki-push"
  url        = "https://loki.k.oneill.net/loki/api/v1/push"
  username   = "loki-push"
  password   = random_password.loki_push.result
  note_value = <<-EOF
    Managed by OpenTofu.

    Push-only Loki credential for host log shipping. It can write logs through
    the /loki/api/v1/push route and cannot query.
  EOF

  section {
    label = "traefik"

    # bcrypt_hash is computed once with the password, so the htpasswd entry
    # the ExternalSecret builds from it never changes between runs.
    field {
      label = "password_hash"
      type  = "CONCEALED"
      value = random_password.loki_push.bcrypt_hash
    }
  }
}
