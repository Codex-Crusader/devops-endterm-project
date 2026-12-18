# DevOps 1 (STDE202) End Term Project

Bhargavaram Krishnapur, 2024SEPVUGP0003

## Purpose

This project sets up an Ubuntu server for a small Python web app. One script installs, secures, and monitors the server.

## Architecture

```
Browser --> Firewall (22, 80, 443) --> nginx (port 80) --> app (127.0.0.1:8000)
                                                            ^
                          cron --> health_check.sh ---------+ (through nginx)
```

- The app runs as a systemd service under the `webapp` user.
- Only nginx can reach the app, because the app listens on `127.0.0.1`.

## Files

- `setup.sh`: sets up a fresh server.
- `app/app.py`: the web app. It has the pages `/` and `/health`.
- `config/`: settings for the app, systemd, nginx, SSH, and cron.
- `scripts/health_check.sh`: checks disk, memory, CPU, and the app.
- `demo.sh`: starts the podman container and shows that each part works.
- `docs/`: troubleshooting notes, the report, and [answers for the professor](docs/for_the_professor.md).

## Setup

You need a fresh Ubuntu 24.04 or 26.04 VM and a user with sudo.

1. On your computer, copy your SSH key to the VM. The setup disables SSH passwords.

   ```
   ssh-copy-id user@SERVER_IP
   ```

2. On the VM, get the project and run the setup.

   ```
   git clone https://github.com/Codex-Crusader/devops-endterm-project.git
   cd devops-endterm-project
   sudo bash setup.sh
   ```

   If you see "Could not get lock", a different program is installing packages. Wait one minute, then run the script again.

3. On your computer, test the app.

   ```
   curl http://SERVER_IP/health
   ```

   The answer is `OK`.

## Setup in a podman container

Use this if you do not have a VM. I used this method.

1. Start an Ubuntu container with systemd. Wait about one minute until it is ready.

   ```
   podman run -d --name devops-endterm --hostname devops-server --systemd=always \
     --cap-add NET_ADMIN,NET_RAW --network bridge \
     -p 127.0.0.1:8080:80 -p 127.0.0.1:2222:22 ubuntu:26.04 \
     bash -c "apt-get update && apt-get install -y systemd systemd-sysv sudo git && exec /sbin/init"
   ```

2. Make an SSH key and copy it to the container.

   ```
   ssh-keygen -t ed25519 -f ~/.ssh/devops_endterm
   podman exec -i devops-endterm bash -c "mkdir -p -m 700 ~/.ssh && cat > ~/.ssh/authorized_keys" < ~/.ssh/devops_endterm.pub
   ```

3. Open the container. Then do step 2 of the setup above.

   ```
   podman exec -it devops-endterm bash
   ```

4. On your computer, test the app and SSH.

   ```
   curl http://localhost:8080/health
   ssh -p 2222 -i ~/.ssh/devops_endterm root@localhost
   ```

## Health check

Cron runs the health check every 5 minutes. It writes a warning when a value is 80% or more.

```
sudo tail /opt/webapp/logs/health.log
```

## Change a setting

1. Edit `config/app.env`.
2. Run `sudo bash setup.sh` again.
