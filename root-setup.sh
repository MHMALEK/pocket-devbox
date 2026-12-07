#!/usr/bin/env bash
# System-level setup. Run as ops from the kit folder: sudo bash root-setup.sh
set -euo pipefail
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"
here=$kit
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a

apt-get update -q
apt-get install -yq \
  slirp4netns passt \
  pkg-config libssl-dev libffi-dev zlib1g-dev libbz2-dev libreadline-dev \
  libsqlite3-dev liblzma-dev libpq-dev sqlite3 \
  tree ncdu dnsutils zip

# Swap so large builds do not hit the OOM killer
if ! swapon --show | grep -q /swapfile; then
  fallocate -l 4G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  grep -q '^/swapfile' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

cat > /etc/sysctl.d/61-devbox.conf <<'SYSCTL'
vm.swappiness = 10
fs.inotify.max_user_watches = 524288
fs.inotify.max_user_instances = 1024
SYSCTL
sysctl --system >/dev/null

timedatectl set-timezone "$TIMEZONE"

# Security updates: nightly, reboot at 04:30 only when required
sed "s/04:30/$REBOOT_TIME/" "$here/files/backup/52unattended-upgrades-local" > /etc/apt/apt.conf.d/52unattended-upgrades-local

# restic: latest release, checksum-verified
tag=$(curl -fsSL https://api.github.com/repos/restic/restic/releases/latest | jq -r .tag_name)
if [ "$(/usr/local/bin/restic version 2>/dev/null | awk '{print "v"$2}')" != "$tag" ]; then
  tmp=$(mktemp -d)
  v=${tag#v}
  curl -fsSL -o "$tmp/r.bz2" "https://github.com/restic/restic/releases/download/$tag/restic_${v}_linux_${arch}.bz2"
  curl -fsSL -o "$tmp/SHA256SUMS" "https://github.com/restic/restic/releases/download/$tag/SHA256SUMS"
  echo "$(grep " restic_${v}_linux_${arch}.bz2\$" "$tmp/SHA256SUMS" | cut -d' ' -f1)  $tmp/r.bz2" | sha256sum -c -
  bunzip2 -c "$tmp/r.bz2" > "$tmp/restic"
  install -m 755 "$tmp/restic" /usr/local/bin/restic
  rm -r "$tmp"
fi

# Backups: scripts, config and daily timer (enabled by devbox-backup-setup once the key is in)
install -d -m 700 /etc/devbox /var/cache/restic
install -m 644 "$here/files/backup/backup-excludes" /etc/devbox/
cat > /etc/devbox/backup.conf <<CONF
# Generated from config.env. No secrets here: the key is in backup.env, the password in restic-password.
RESTIC_REPOSITORY="$BACKUP_REPOSITORY"
AWS_DEFAULT_REGION=$BACKUP_REGION
BACKUP_HOST=$DEVBOX_NAME
BACKUP_ALERT_GB=$BACKUP_ALERT_GB
BACKUP_PATHS="/home/dev/projects /home/dev/.claude /home/dev/.config /home/dev/.oci /home/dev/.supabase /home/dev/.local/share/com.vercel.cli /home/dev/.local/share/code-server/User"
CONF
install -m 755 "$here/files/backup/devbox-backup" "$here/files/backup/devbox-backup-setup" /usr/local/sbin/
sed "s/03:15/$BACKUP_TIME/" "$here/files/backup/devbox-backup.timer" > /etc/systemd/system/devbox-backup.timer
install -m 644 "$here/files/backup/devbox-backup.service" \
  "$here/files/backup/devbox-notify-failure@.service" /etc/systemd/system/

# Phone alerts through ntfy: a random topic acts as the address; subscribe to it in the ntfy app
install -m 755 "$here/files/notify" /usr/local/bin/notify
# On-demand backups: dev writes to a request file, a path unit starts the backup as root
install -m 755 "$here/files/backup/backup-now" /usr/local/bin/backup-now
install -m 644 "$here/files/backup/devbox-backup-request.path" /etc/systemd/system/
install -d -m 755 /var/lib/devbox
install -d -m 2770 -o root -g dev /var/lib/devbox/requests
systemctl daemon-reload
systemctl enable --now devbox-backup-request.path
if [ ! -s /etc/devbox/ntfy.conf ]; then
  printf 'NTFY_SERVER=https://ntfy.sh\nNTFY_TOPIC=devbox-%s\n' "$(openssl rand -hex 12)" > /etc/devbox/ntfy.conf
fi
chmod 755 /etc/devbox; chmod 644 /etc/devbox/ntfy.conf /etc/devbox/backup.conf /etc/devbox/backup-excludes
systemctl daemon-reload
echo "root setup done"
