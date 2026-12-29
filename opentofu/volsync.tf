# Logins for the VolSync restic repositories of iSCSI volumes. Each volume is
# backed up to a local repository on fs2 and a remote one on the Hetzner
# Storage Box. Both use the existing restic password (`resticprofile`), and the
# remote one uses the existing rclone crypt passwords (`resticprofile-rclone`).

# Remote repositories. The Storage Box sub-account is in hetzner.tf.
resource "onepassword_item" "hetzner_volsync" {
  vault      = data.onepassword_vault.infra.uuid
  title      = "hetzner-volsync"
  url        = local.hetzner_storage_box_urls.volsync
  username   = hcloud_storage_box_subaccount.volsync.username
  password   = random_password.storage_box_volsync.result
  note_value = <<-EOF
    Managed by OpenTofu.

    This login item holds the raw Hetzner Storage Box WebDAV credentials for the VolSync repositories.
    The companion secure note `hetzner-volsync-rclone` stores `RCLONE_CONFIG_HETZNER_WEBDAV_VOLSYNC_PASS`, which must be the literal output of `rclone obscure` for this item's raw built-in password.
    `./scripts/bootstrap-secrets --apply rclone` fills in the companion field if it is missing. It does not replace an existing one, so after rotating this password, delete the companion field first.
  EOF

  section {
    label = "credentials"

    field {
      label = "url"
      value = local.hetzner_storage_box_urls.volsync
    }
  }
}

# Companion item written by `bootstrap-secrets`. See the comment on
# hetzner_restic_rclone in secrets.tf for why it is separate.
data "onepassword_item" "hetzner_volsync_rclone" {
  vault = data.onepassword_vault.infra.uuid
  title = "hetzner-volsync-rclone"
}

locals {
  hetzner_volsync_rclone_fields = merge([
    for _, sec in data.onepassword_item.hetzner_volsync_rclone.section_map : {
      for k, v in sec.field_map : k => v.value
    }
  ]...)
}

resource "terraform_data" "validate_hetzner_volsync_rclone" {
  lifecycle {
    precondition {
      condition     = can(local.hetzner_volsync_rclone_fields["RCLONE_CONFIG_HETZNER_WEBDAV_VOLSYNC_PASS"])
      error_message = "1Password item 'hetzner-volsync-rclone' must contain RCLONE_CONFIG_HETZNER_WEBDAV_VOLSYNC_PASS as a pre-obscured rclone WebDAV password. Run './scripts/bootstrap-secrets --apply rclone'."
    }
  }
}

# Local repositories, served by a cluster-internal rest-server.
resource "random_password" "volsync_rest_server" {
  length  = 32
  special = false
}

resource "onepassword_item" "volsync_local" {
  vault      = data.onepassword_vault.infra.uuid
  title      = "volsync-local"
  username   = "volsync"
  password   = random_password.volsync_rest_server.result
  note_value = <<-EOF
    Managed by OpenTofu.

    This login item holds the rest-server login for the local VolSync repositories.
  EOF

  section {
    label = "credentials"

    # bcrypt_hash is computed once with the password, so the htpasswd entry
    # the ExternalSecret builds from it never changes between runs.
    field {
      label = "password_hash"
      type  = "CONCEALED"
      value = random_password.volsync_rest_server.bcrypt_hash
    }
  }
}
