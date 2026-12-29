# Heartbeat canary meta-monitoring for self-hosted healthchecks
#
# Flow: CronJob pings canary hourly -> canary times out after 50min -> goes DOWN
#       -> sends email to cloud -> cloud receives ping -> stays green
#
# The CronJob is in kubernetes/healthchecks/cronjob-canary-ping.yaml
# This tests: healthchecks app, DB, sendalerts, SMTP relay, Fastmail delivery

# Look up email channel on cloud instance
data "healthchecksio_channel" "cloud_email" {
  provider = healthchecksio.cloud
  kind     = "email"
}

# Cloud check - receives email pings from self-hosted heartbeat canary
resource "healthchecksio_check" "self_hosted_monitor" {
  provider = healthchecksio.cloud

  name     = "hc.k.oneill.net"
  desc     = "Self-hosted healthchecks - receives email ping from heartbeat canary"
  timeout  = 3600 # 1 hour - expects email ping every hour
  grace    = 1800 # 30 minutes grace for email delivery delays
  channels = [data.healthchecksio_channel.cloud_email.id]
}

# Look up email channel on canary project (configured to email cloud check)
data "healthchecksio_channel" "canary_email" {
  provider = healthchecksio.canary
  kind     = "email"
}

# Self-hosted heartbeat canary - pinged hourly by CronJob, times out after 50min
# Each DOWN transition triggers email to cloud check
resource "healthchecksio_check" "heartbeat_canary" {
  provider = healthchecksio.canary

  name     = "Heartbeat Canary"
  desc     = "Pinged hourly by CronJob, times out after 50min, DOWN alert emails cloud"
  timeout  = 3000 # 50 minutes - goes DOWN 10min before next hourly ping
  grace    = 300  # 5 minutes
  channels = [data.healthchecksio_channel.canary_email.id]
}

# =============================================================================
# Self-hosted checks (main project)
# =============================================================================

# Look up email channel on self-hosted main project
data "healthchecksio_channel" "selfhosted_email" {
  provider = healthchecksio.selfhosted
  kind     = "email"
}

# ezShare CPAP sync - hourly job, alerts after 48h without a complete sync
resource "healthchecksio_check" "ezshare_sync" {
  provider = healthchecksio.selfhosted

  name     = "ezshare-sync"
  desc     = "Hourly ezShare CPAP data sync"
  tags     = ["cpap", "kubernetes", "ezshare"]
  timeout  = 172800 # 48 hours
  grace    = 3600   # 1 hour
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# Daily safeguard: alerts if any main-project check has no notification channel
resource "healthchecksio_check" "channel_audit" {
  provider = healthchecksio.selfhosted

  name     = "healthchecks-channel-audit"
  desc     = "Daily audit for checks without a notification channel"
  tags     = ["healthchecks", "kubernetes"]
  timeout  = 93600 # 26 hours
  grace    = 7200  # 2 hours
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# mbsync - daily one-way Fastmail-to-Maildir backup mirror
resource "healthchecksio_check" "mbsync" {
  provider = healthchecksio.selfhosted

  name     = "mbsync"
  desc     = "Daily Fastmail-to-Maildir mirror via mbsync"
  tags     = ["backup", "kubernetes", "mbsync"]
  timeout  = 129600 # 36 hours — alert only after ~1.5 days with no successful run
  grace    = 3600   # 1 hour
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# Got Your Back - full weekly Gmail backup
resource "healthchecksio_check" "gyb_full" {
  provider = healthchecksio.selfhosted

  name     = "got-your-back-full"
  desc     = "Weekly full Gmail backup via Got Your Back"
  tags     = ["backup", "kubernetes", "gyb"]
  timeout  = 604800 # 7 days
  grace    = 86400  # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# Got Your Back - incremental backup every 4 hours
resource "healthchecksio_check" "gyb_incremental" {
  provider = healthchecksio.selfhosted

  name     = "got-your-back-incremental"
  desc     = "Incremental Gmail backup via Got Your Back"
  tags     = ["backup", "kubernetes", "gyb"]
  timeout  = 28800 # 8 hours (allows one missed run)
  grace    = 14400 # 4 hours
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# rsnapshot daily backup
resource "healthchecksio_check" "rsnapshot_daily" {
  provider = healthchecksio.selfhosted

  name     = "rsnapshot-daily"
  desc     = "Daily rsnapshot backup"
  tags     = ["backup", "kubernetes", "rsnapshot"]
  timeout  = 86400 # 1 day
  grace    = 86400 # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# rsnapshot weekly backup
resource "healthchecksio_check" "rsnapshot_weekly" {
  provider = healthchecksio.selfhosted

  name     = "rsnapshot-weekly"
  desc     = "Weekly rsnapshot backup"
  tags     = ["backup", "kubernetes", "rsnapshot"]
  timeout  = 604800 # 7 days
  grace    = 86400  # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# rsnapshot monthly backup
resource "healthchecksio_check" "rsnapshot_monthly" {
  provider = healthchecksio.selfhosted

  name     = "rsnapshot-monthly"
  desc     = "Monthly rsnapshot backup"
  tags     = ["backup", "kubernetes", "rsnapshot"]
  timeout  = 2678400 # 31 days
  grace    = 86400   # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# Velero daily backup validation
resource "healthchecksio_check" "velero_daily" {
  provider = healthchecksio.selfhosted

  name     = "velero-daily-backup"
  desc     = "Daily Velero backup validation"
  tags     = ["backup", "kubernetes", "velero"]
  timeout  = 86400 # 1 day
  grace    = 86400 # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# VolSync backup coverage - pinged hourly while every enrolled volume has a
# recent local and remote backup
resource "healthchecksio_check" "volsync_coverage" {
  provider = healthchecksio.selfhosted

  name     = "volsync-coverage"
  desc     = "Every enrolled volume has recent VolSync backups"
  tags     = ["backup", "kubernetes", "volsync"]
  timeout  = 86400 # 1 day
  grace    = 86400 # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# Alerting heartbeat - Alertmanager forwards vmalert's always-firing
# Watchdog alert every 5 minutes; silence means alerting is down
resource "healthchecksio_check" "watchdog" {
  provider = healthchecksio.selfhosted

  name     = "watchdog"
  slug     = "watchdog"
  desc     = "Heartbeat from the vmalert Watchdog alert via Alertmanager"
  tags     = ["monitoring", "kubernetes"]
  timeout  = 600 # 10 minutes
  grace    = 600 # 10 minutes
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# Kubernetes control-plane backup - runs daily
resource "healthchecksio_check" "cluster_backup" {
  provider = healthchecksio.selfhosted

  name     = "cluster-backup"
  slug     = "cluster-backup"
  desc     = "Daily Kubernetes control-plane backup"
  tags     = ["backup", "kubernetes", "etcd"]
  timeout  = 129600 # 36 hours
  grace    = 3600   # 1 hour
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# =============================================================================
# kube-restic checks
# =============================================================================

# kube-restic Hetzner backup - expects ping every 24 hours
resource "healthchecksio_check" "kube_restic_hetzner_backup" {
  provider = healthchecksio.selfhosted

  name     = "kube-restic-hetzner-backup"
  desc     = "Daily Hetzner restic backup from Kubernetes"
  tags     = ["backup", "kubernetes", "restic"]
  timeout  = 86400 # 1 day
  grace    = 86400 # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# kube-restic Hetzner forget - expects ping every 24 hours
resource "healthchecksio_check" "kube_restic_hetzner_forget" {
  provider = healthchecksio.selfhosted

  name     = "kube-restic-hetzner-forget"
  desc     = "Daily Hetzner restic forget/prune from Kubernetes"
  tags     = ["backup", "kubernetes", "restic"]
  timeout  = 86400 # 1 day
  grace    = 86400 # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# kube-restic Hetzner check - weekly integrity check
resource "healthchecksio_check" "kube_restic_hetzner_check" {
  provider = healthchecksio.selfhosted

  name     = "kube-restic-hetzner-check"
  desc     = "Weekly Hetzner restic integrity check from Kubernetes"
  tags     = ["backup", "kubernetes", "restic"]
  timeout  = 604800 # 7 days
  grace    = 86400  # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# kube-restic hetzner-main-copy - copies main backup to Hetzner
resource "healthchecksio_check" "kube_restic_hetzner_main_copy" {
  provider = healthchecksio.selfhosted

  name     = "kube-restic-hetzner-main-copy-copy"
  desc     = "Daily copy of main restic backup to Hetzner"
  tags     = ["backup", "kubernetes", "restic"]
  timeout  = 86400  # 1 day
  grace    = 108000 # 30 hours - allow one failure + next day to complete
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# kube-restic hetzner-xtal-copy - copies xtal backup to Hetzner
resource "healthchecksio_check" "kube_restic_hetzner_xtal_copy" {
  provider = healthchecksio.selfhosted

  name     = "kube-restic-hetzner-xtal-copy-copy"
  desc     = "Daily copy of xtal restic backup to Hetzner"
  tags     = ["backup", "kubernetes", "restic"]
  timeout  = 86400  # 1 day
  grace    = 108000 # 30 hours - allow one failure + next day to complete
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# kube-restic xtal-hetzner-forget - daily forget/prune on xtal Hetzner repo
resource "healthchecksio_check" "kube_restic_xtal_hetzner_forget" {
  provider = healthchecksio.selfhosted

  name     = "kube-restic-xtal-hetzner-forget"
  desc     = "Daily forget/prune on xtal Hetzner repo"
  tags     = ["backup", "kubernetes", "restic"]
  timeout  = 86400  # 1 day
  grace    = 108000 # 30 hours - allow one failure + next day to complete
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# kube-restic xtal-hetzner-check - weekly integrity check on xtal Hetzner repo
resource "healthchecksio_check" "kube_restic_xtal_hetzner_check" {
  provider = healthchecksio.selfhosted

  name     = "kube-restic-xtal-hetzner-check"
  desc     = "Weekly integrity check on xtal Hetzner repo"
  tags     = ["backup", "kubernetes", "restic"]
  timeout  = 604800 # 7 days
  grace    = 86400  # 1 day
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}

# Ansible idempotency test - daily verification that playbooks are idempotent
resource "healthchecksio_check" "ansible_idempotency_test" {
  provider = healthchecksio.selfhosted

  name     = "ansible-idempotency-test"
  desc     = "Daily Ansible idempotency smoke test via Semaphore and ARA"
  tags     = ["ansible", "kubernetes", "semaphore"]
  timeout  = 86400 # 1 day
  grace    = 14400 # 4 hours - allow for slow runs or one retry
  channels = [data.healthchecksio_channel.selfhosted_email.id]
}
