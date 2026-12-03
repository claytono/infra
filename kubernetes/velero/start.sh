#!/bin/sh
set -e

HETZNER_PASS="$(cat /secrets/hetzner_pass)"
ENCRYPTION_PASSWORD="$(cat /secrets/encryption_password)"

OBSCURED_HETZNER_PASS="$(rclone obscure "$HETZNER_PASS")"
OBSCURED_ENCRYPTION_PASSWORD="$(rclone obscure "$ENCRYPTION_PASSWORD")"
# The secret holds the sub-account's WebDAV URL; SFTP uses the same host.
HETZNER_HOST="$(sed -E 's#^https?://##; s#/.*$##' /secrets/hetzner_url)"

# SFTP, not WebDAV: Hetzner's WebDAV can't store file times, so after an
# overwrite rclone serve s3 reports the previous write's time, and kopia's
# maintenance clock check fails. Port 23 also runs md5sum, so crypt checks
# every upload. connections stays under Hetzner's 10 per account, which the
# exporter's WebDAV listing shares. host_keys are Hetzner's published Storage
# Box keys (https://docs.hetzner.com/storage/storage-box/general/#ssh-host-keys).
cat > /tmp/rclone.conf <<EOF
[hetzner]
type = sftp
host = ${HETZNER_HOST}
port = 23
user = $(cat /secrets/hetzner_user)
pass = ${OBSCURED_HETZNER_PASS}
host_keys = ecdsa-sha2-nistp521 AAAAE2VjZHNhLXNoYTItbmlzdHA1MjEAAAAIbmlzdHA1MjEAAACFBAGK0po6usux4Qv2d8zKZN1dDvbWjxKkGsx7XwFdSUCnF19Q8psHEUWR7C/LtSQ5crU/g+tQVRBtSgoUcE8T+FWp5wBxKvWG2X9gD+s9/4zRmDeSJR77W6gSA/+hpOZoSE+4KgNdnbYSNtbZH/dN74EG7GLb/gcIpbUUzPNXpfKl7mQitw==,ssh-rsa AAAAB3NzaC1yc2EAAAABIwAAAQEA5EB5p/5Hp3hGW1oHok+PIOH9Pbn7cnUiGmUEBrCVjnAw+HrKyN8bYVV0dIGllswYXwkG/+bgiBlE6IVIBAq+JwVWu1Sss3KarHY3OvFJUXZoZyRRg/Gc/+LRCE7lyKpwWQ70dbelGRyyJFH36eNv6ySXoUYtGkwlU5IVaHPApOxe4LHPZa/qhSRbPo2hwoh0orCtgejRebNtW5nlx00DNFgsvn8Svz2cIYLxsPVzKgUxs8Zxsxgn+Q/UvR7uq4AbAhyBMLxv7DjJ1pc7PJocuTno2Rw9uMZi1gkjbnmiOh6TTXIEWbnroyIhwc8555uto9melEUmWNQ+C+PwAK+MPw==,ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIICf9svRenC/PLKIL9nk6K/pxQgoiFC41wTNvoIncOxs
shell_type = unix
md5sum_command = md5sum
sha1sum_command = sha1sum
connections = 4

[hetzner_velero]
type = crypt
remote = hetzner:
filename_encryption = standard
directory_name_encryption = true
password = ${OBSCURED_ENCRYPTION_PASSWORD}
EOF

export RCLONE_CONFIG=/tmp/rclone.conf

echo "Creating encrypted 'data' directory via Hetzner SFTP..."
rclone mkdir hetzner_velero:data
echo "✓ Created encrypted data directory"

echo "Waiting for directory to be visible..."
sleep 3

for i in 1 2 3; do
    if rclone lsd hetzner_velero: 2>/dev/null | grep -q "data"; then
        echo "✓ Verified 'data' bucket directory exists and is visible via hetzner_velero"
        break
    fi
    echo "⚠ Waiting for 'data' directory to be visible via hetzner_velero (attempt $i/3)..."
    sleep 2
done

if ! rclone lsd hetzner_velero: 2>/dev/null | grep -q "data"; then
    echo "✗ ERROR: 'data' directory not visible via hetzner_velero after retries"
    echo "Directory listing (encrypted names):"
    rclone lsd hetzner_velero: 2>&1 || echo "Failed to list directories"
    exit 1
fi

# Note: --no-cleanup flag is added via deployment args to prevent automatic cleanup of empty dirs
exec rclone "$@"
