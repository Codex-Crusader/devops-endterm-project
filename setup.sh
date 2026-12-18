#!/bin/bash
# Sets up the server on a fresh Ubuntu VM. Run: sudo bash setup.sh
set -euo pipefail   # stop at the first error

cd "$(dirname "$0")"

if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Run this script with sudo."
    exit 1
fi

# This script disables SSH passwords. Without a key, you lose access to the server.
login_home=$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)
if [ ! -s "$login_home/.ssh/authorized_keys" ]; then
    echo "ERROR: No SSH key found. Run ssh-copy-id from your computer first."
    exit 1
fi

echo "== 1. Install packages"
apt-get update
apt-get install -y python3 nginx ufw openssh-server cron curl dnsutils iputils-ping iproute2 procps

echo "== 2. Create the service user and the directories"
id webapp &> /dev/null || useradd --system --no-create-home --shell /usr/sbin/nologin webapp
mkdir -p /opt/webapp/logs
cp -R app config scripts /opt/webapp/

# root owns the files. The webapp user can read them, but it can write only to logs.
chown -R root:webapp /opt/webapp
chown -R webapp:webapp /opt/webapp/logs
chmod -R u=rwX,g=rX,o= /opt/webapp
chmod 750 /opt/webapp/scripts/health_check.sh

echo "== 3. Start the app"
cp config/webapp.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable webapp
systemctl restart webapp

echo "== 4. Set up nginx"
cp config/nginx.conf /etc/nginx/sites-available/webapp
ln -sf /etc/nginx/sites-available/webapp /etc/nginx/sites-enabled/webapp
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl restart nginx

echo "== 5. Disable SSH passwords"
# SSH uses the first value that it finds, so the file name starts with 00
cp config/sshd.conf /etc/ssh/sshd_config.d/00-webapp.conf
systemctl restart ssh

echo "== 6. Set up the firewall"
ufw default deny incoming
ufw allow 22/tcp    # SSH
ufw allow 80/tcp    # HTTP
ufw allow 443/tcp   # HTTPS
ufw --force enable

echo "== 7. Schedule the health check"
cp config/health.cron /etc/cron.d/webapp-health
systemctl enable --now cron

echo "== 8. Test the app"
curl -fsS --retry 5 --retry-delay 1 http://localhost/health
echo "Setup is complete."
