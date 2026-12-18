#!/bin/bash
# Sets up the server on a fresh Ubuntu VM. Run: sudo bash setup.sh
set -euo pipefail   # stop at the first error

cd "$(dirname "$0")"

if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Run this script with sudo."
    exit 1
fi

echo "== 1. Install packages"
apt-get update
apt-get install -y python3 nginx ufw openssh-server cron curl dnsutils iputils-ping iproute2 procps

echo "== 2. Create the service user and the directories"
id webapp &> /dev/null || useradd --system --no-create-home --shell /usr/sbin/nologin webapp
mkdir -p /opt/webapp/logs
cp -R app config /opt/webapp/

# root owns the files. The webapp user can read them, but it can write only to logs.
chown -R root:webapp /opt/webapp
chown -R webapp:webapp /opt/webapp/logs
chmod -R u=rwX,g=rX,o= /opt/webapp

echo "== 3. Start the app"
cp config/webapp.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable webapp
systemctl restart webapp
