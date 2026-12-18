# Local web login for qbit_manage (kubernetes/qbit-manage).
#
# qbit_manage requires a login for its web UI and API. The Deployment passes
# this item to QBT_WEB_USERNAME and QBT_WEB_PASSWORD, which create the login
# when none exists yet. The same login lets scripts call the API with HTTP
# Basic from inside the pod (.agents/rules/kubernetes/qbittorrent.md), and is
# the fallback when OpenID Connect sign-in through Authentik fails.

resource "random_password" "qbit_manage_web" {
  length  = 32
  special = false
  # qbit_manage rejects a password without three of: upper case, lower case,
  # digits and special characters.
  min_upper   = 1
  min_lower   = 1
  min_numeric = 1
}

resource "onepassword_item" "qbit_manage_web" {
  vault      = data.onepassword_vault.infra.uuid
  title      = "qbit-manage-web"
  url        = "https://qbit-manage.k.oneill.net"
  username   = "qbit-manage"
  password   = random_password.qbit_manage_web.result
  note_value = <<-EOF
    Managed by OpenTofu.

    Local web login for qbit_manage. It only seeds the login: changing it here
    does not change qbit_manage's stored login unless the pod starts once with
    QBT_WEB_PASSWORD_RESET=true.
  EOF
}
