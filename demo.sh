#!/bin/bash
# Starts the server container on my computer and shows that each part works.

# Show a command, then run it
show() {
    echo
    echo "\$ $*"
    "$@"
}

# The same, but on the server
server() {
    echo
    echo "server# $*"
    podman exec devops-endterm "$@"
}

podman start devops-endterm
echo "Wait for the app..."
curl -s --retry 60 --retry-delay 1 --retry-all-errors http://localhost:8080/health > /dev/null

echo; echo "== 1. The app works through nginx"
show curl -s -i http://localhost:8080/
show curl -s -i http://localhost:8080/health

echo; echo "== 2. The services run, and the app uses the webapp user"
server systemctl is-active webapp nginx ssh.socket cron
server ps -o user,pid,cmd -C python3

echo; echo "== 3. Only nginx and SSH accept connections from outside"
server ss -tln
server ufw status

echo; echo "== 4. SSH accepts keys only"
show ssh -p 2222 -i ~/.ssh/devops_endterm root@localhost hostname
show ssh -p 2222 -o PubkeyAuthentication=no root@localhost hostname

echo; echo "== 5. The health check"
server sudo -u webapp /opt/webapp/scripts/health_check.sh
