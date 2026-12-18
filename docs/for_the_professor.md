# For the professor

This file explains each part of the project and answers questions about it.

Contents:

1. [The project in one minute](#1-the-project-in-one-minute)
2. [Diagrams](#2-diagrams)
3. [What each file does](#3-what-each-file-does)
4. [Merge conflict](#4-merge-conflict)
5. [Questions and answers](#5-questions-and-answers)
6. [Limits of this project](#6-limits-of-this-project)

## 1. The project in one minute

A small Python app runs on an Ubuntu server. nginx receives the requests and sends them to the app. A firewall and SSH keys protect the server. A script checks the server every 5 minutes. `setup.sh` builds all of this on a fresh server.

To see it work, run `./demo.sh`.

## 2. Diagrams

### Architecture

```mermaid
flowchart LR
    PC[My computer] --> FW[Firewall: 22, 80, 443]
    FW --> NG[nginx: port 80]
    NG --> APP[Python app: 127.0.0.1 port 8000]
    CRON[cron: every 5 minutes] --> HC[health_check.sh]
    HC --> NG
    HC --> LOG[health.log]
```

### How an HTTP request travels

```mermaid
sequenceDiagram
    participant B as Browser
    participant D as DNS server
    participant N as nginx (port 80)
    participant A as App (port 8000)
    B->>D: What is the IP address of this name?
    D-->>B: The IP address
    B->>N: TCP connection, then GET /health
    N->>A: GET /health
    A-->>N: 200 OK
    N-->>B: 200 OK
```

### What setup.sh does

```mermaid
flowchart TD
    A{Root user?} -- no --> X[Stop with an error]
    A -- yes --> B{SSH key found?}
    B -- no --> X
    B -- yes --> C[1. Install packages]
    C --> D[2. Create user and directories]
    D --> E[3. Start the app]
    E --> F[4. Set up nginx]
    F --> G[5. Disable SSH passwords]
    G --> H[6. Set up the firewall]
    H --> I[7. Schedule the health check]
    I --> J[8. Test the app]
```

### What health_check.sh does

```mermaid
flowchart TD
    A{Can it write to the log?} -- no --> X[Stop with an error]
    A -- yes --> B[Measure disk, memory, CPU]
    B --> C{80% or more?}
    C -- yes --> W[Log WARNING]
    C -- no --> O[Log OK]
    W --> D{Does /health answer?}
    O --> D
    D -- yes --> P[Log OK]
    D -- no --> Q[Log WARNING]
```

### Git branches

```mermaid
flowchart TD
    M1[main: app and nginx] --> S[feature/security]
    M1 --> H[feature/health-check]
    S -- pull request 1 --> M2[main]
    M2 -- merge, conflict in setup.sh --> H2[feature/health-check, fixed]
    H --> H2
    H2 -- pull request 2 --> M3[main]
    M3 --> T[tag v1.0]
```

## 3. What each file does

### app/app.py

| Code | What it does |
|---|---|
| `import os` | Lets the app read environment variables. |
| `from http.server import ...` | Gets the web server that comes with Python. No extra package is necessary. |
| `os.environ["APP_PORT"]` | Reads a setting. If the setting is missing, the app stops with an error. |
| `int(...)` | Changes the port from text to a number. |
| `PAGES = {...}` | Connects each path to its text. |
| `class Handler(...)` | Tells the server how to answer a request. |
| `def do_GET(self)` | Runs for each GET request. |
| `status = 200 if ... else 404` | 200 means OK. 404 means that the page does not exist. |
| `send_response`, `send_header`, `end_headers` | Send the status and the headers. |
| `self.wfile.write(...)` | Sends the text. `encode()` changes the text to bytes. |
| `serve_forever()` | Keeps the app running and waits for requests. |

### config/app.env

| Setting | What it does |
|---|---|
| `APP_HOST=127.0.0.1` | The app accepts connections only from its own server. |
| `APP_PORT=8000` | The port of the app. |
| `APP_MESSAGE` | The text on the main page. |

### config/webapp.service

| Line | What it does |
|---|---|
| `After=network.target` | Starts the app after the network setup. |
| `User=webapp` | Runs the app as the `webapp` user, not as root. |
| `EnvironmentFile=` | Loads `app.env` into environment variables. |
| `ExecStart=` | The command that starts the app. |
| `Restart=on-failure` | Starts the app again if it crashes. |
| `WantedBy=multi-user.target` | Starts the app when the server boots. |

### config/nginx.conf

| Line | What it does |
|---|---|
| `listen 80` | Waits for HTTP requests on port 80. |
| `location /` | Applies to all paths. |
| `proxy_pass http://127.0.0.1:8000` | Sends the request to the app. |
| `proxy_set_header Host` | Tells the app which host name the user asked for. |
| `proxy_set_header X-Real-IP` | Tells the app the IP address of the user. |

### config/sshd.conf

| Line | What it does |
|---|---|
| `PubkeyAuthentication yes` | Permits login with an SSH key. |
| `PasswordAuthentication no` | Stops login with a password. |
| `KbdInteractiveAuthentication no` | Stops a second method that can also ask for a password. |

### config/health.cron

`*/5 * * * * webapp /opt/webapp/scripts/health_check.sh > /dev/null`

- `*/5 * * * *` means every 5 minutes. The five fields are minute, hour, day, month, and day of the week.
- `webapp` is the user that runs the script.
- `> /dev/null` hides the screen output. The script writes to its own log file.

### scripts/health_check.sh

| Code | What it does |
|---|---|
| `LOG`, `URL`, `LIMIT` | Settings at the top, so they are easy to change. |
| `touch "$LOG"` | Tests that the script can write to the log. If not, the script stops. |
| `log()` | Adds the date and time. `tee -a` shows the line and adds it to the file. |
| `check()` | Compares a value with the limit. `-ge` means "greater than or equal". |
| `df --output=pcent /` | Shows how full the disk is. `tr -dc '0-9'` keeps only the digits. |
| `free \| awk ...` | Calculates used memory divided by total memory. |
| `vmstat 1 2` | Measures the CPU for one second. The script calculates 100 minus the idle time. |
| `curl -fs --max-time 5` | Asks for `/health`. `-f` makes an HTTP error a failure. It waits 5 seconds maximum. |

### setup.sh

| Code | What it does |
|---|---|
| `set -e` | Stops the script at the first error. |
| `set -u` | Makes an unknown variable an error. |
| `set -o pipefail` | Makes a pipe fail if one command in it fails. |
| `cd "$(dirname "$0")"` | Goes to the project folder, so the script works from any location. |
| `"$EUID" -ne 0` | Checks for root. |
| `authorized_keys` check | Stops if there is no SSH key. This prevents a lockout. |
| `id webapp ... \|\| useradd` | Makes the user only if it does not exist. |
| `--system --no-create-home --shell /usr/sbin/nologin` | Makes a service user that cannot log in. |
| `chown`, `chmod` | Set the owner and the permissions. |
| `systemctl daemon-reload` | Makes systemd read the new service file. |
| `systemctl enable` | Starts the service at each boot. |
| `ln -sf` | Enables the nginx site with a link. |
| `nginx -t` | Tests the nginx configuration before the restart. |
| `ufw default deny incoming` | Blocks all incoming traffic that has no rule. |
| `ufw --force enable` | Starts the firewall and does not ask a question. |
| `curl ... --retry 5` | Tests the app at the end. It tries again if the app is not ready. |

### demo.sh

It starts the container on my computer, then shows the app, the services, the ports, the firewall, SSH, and the health check.

### .gitignore

It keeps logs, private keys, and editor files out of Git.

## 4. Merge conflict

This conflict was planned. Two branches changed the same lines at the end of `setup.sh`:

- `feature/security` added the SSH and firewall steps as steps 5 and 6.
- `feature/health-check` added the health check as step 5.

Pull request 1 (`feature/security`) merged first. Then pull request 2 had a conflict.

```
$ git switch feature/health-check
$ git merge main
Auto-merging setup.sh
CONFLICT (content): Merge conflict in setup.sh
Automatic merge failed; fix conflicts and then commit the result.
```

Git marked the two versions (shortened here):

```
<<<<<<< HEAD
echo "== 5. Schedule the health check"
...
=======
echo "== 5. Disable SSH passwords"
...
echo "== 6. Set up the firewall"
...
>>>>>>> main
```

The server needs all of these steps, so I kept both versions:

1. I removed the three marker lines.
2. I put the steps in this order: SSH (5), firewall (6), health check (7), test (8).
3. I committed the result and pushed the branch. Then pull request 2 merged.

## 5. Questions and answers

### Server and deployment

**Why does the app have its own user?**
If an attacker controls the app, the attacker gets only the rights of `webapp`. This user cannot log in and cannot change the code.

**What are the permissions?**

| Path | Owner | Mode | Meaning |
|---|---|---|---|
| `/opt/webapp/app` | `root:webapp` | 750 | root can write, `webapp` can read, others get nothing |
| `app.py` | `root:webapp` | 640 | the same, for a file |
| `health_check.sh` | `root:webapp` | 750 | `webapp` can also run it |
| `/opt/webapp/logs` | `webapp:webapp` | 750 | `webapp` can write here |

**What do the numbers mean?**
Read is 4, write is 2, and execute is 1. The three digits are for the owner, the group, and others. Thus, 750 is `rwx`, `r-x`, and nothing.

**What is systemd?**
It is the program that starts and controls services on Ubuntu. It starts the app at boot and restarts it after a crash.

**What is the difference between `start` and `enable`?**
`start` runs the service now. `enable` runs it at each boot.

**If you stop the service, why does it not restart?**
`Restart=on-failure` applies only to a crash. `systemctl stop` is not a crash. If I kill the app with `kill -9`, systemd starts it again.

**Where are the app logs?**
Run `journalctl -u webapp`.

**What is a reverse proxy?**
It is a server that receives requests for a different server. Here, nginx receives them for the app.

**Why use nginx? Why not open the app directly?**
nginx is made for public traffic. It can also add HTTPS later. The app can stay private and does not need root for port 80.

**Why are settings not in the code?**
I can change a setting and not touch the code. The same code can run on different servers.

**Where do passwords go?**
This app has no passwords. If it had one, I would keep it in a file that is not in Git.

### Network and security

**What is the difference between `127.0.0.1` and `0.0.0.0`?**
`127.0.0.1` accepts connections only from the same machine. `0.0.0.0` accepts connections on all IPv4 addresses of the machine.

**Why are SSH keys better than passwords?**
A password can be guessed. A key is too long to guess, and the private key never leaves my computer.

**How does an SSH key work?**
The server has the public key. My computer has the private key. My computer signs data with the private key, and the server checks it with the public key.

**Why does the SSH file name start with `00`?**
SSH uses the first value that it finds. Some cloud servers have a file `50-cloud-init.conf` that permits passwords. The `00` file comes first.

**Can root log in with SSH?**
Yes, but only with a key. This is the Ubuntu default, and I use it in the container. On a real server, I would use a normal user with sudo and set `PermitRootLogin no`.

**What does the firewall do?**
It blocks all incoming traffic except ports 22 (SSH), 80 (HTTP), and 443 (HTTPS).

**Why does ping work if only three ports are open?**
Ping uses ICMP, and ICMP has no ports. ufw permits ping by default.

**Why does port 443 not answer?**
The firewall permits it, because the task asks for it. But no program listens there, because there is no certificate.

**How would you add HTTPS?**
I would get a domain name and a certificate from Let's Encrypt with `certbot`. Then nginx would listen on port 443.

**What are the layers of a request?**

| Layer | Here |
|---|---|
| Application | HTTP, DNS, SSH |
| Transport | TCP, port 80 |
| Internet | IP addresses |
| Link | Ethernet or Wi-Fi |

**What does DNS do?**
It changes a name to an IP address. For example, `dig +short github.com` shows the address of GitHub. The name `localhost` does not need a DNS server.

**What is the TCP handshake?**
Three messages open a connection: SYN, SYN-ACK, and ACK.

**What do `curl`, `ss`, `ping`, and `dig` show?**
`curl` tests HTTP. `ss` shows which ports listen. `ping` tests if a machine answers. `dig` tests DNS.

### Troubleshooting

**How do you find a problem?**
I follow the path of the request: network, firewall, nginx, app. I test each part until I find the one that fails.

**What does each symptom mean?**

| Symptom | Probable cause |
|---|---|
| 502 Bad Gateway | nginx works, but the app does not |
| 404 Not found | The app works, but the page does not exist |
| Connection refused | No program listens on the port |
| Timeout | A firewall drops the traffic, or the server is off |

The real examples are in [troubleshooting.md](troubleshooting.md).

### Scripts

**Can you run `setup.sh` two times?**
Yes. It does not make the user again, and it does not delete the logs.

**What happens if a step fails?**
`set -e` stops the script, so it does not continue with a broken server.

**Why does `health_check.sh` not use `set -e`?**
It must continue if one check fails, so that it can report the other checks.

**Why does the health check use nginx and not port 8000?**
This tests nginx and the app together.

**Why is the limit 80%?**
It gives a warning before the resource is full. You can change `LIMIT` at the top of the script.

### Git

**Why use branches?**
Each feature is separate, so `main` continues to work.

**What is a pull request?**
It is a request to merge a branch. A teammate can review the change before the merge.

**What causes a merge conflict?**
Two branches change the same lines. Git cannot decide which version is correct.

**What is a tag?**
It is a fixed name for one commit. `v1.0` marks the first release.

**What is the difference between `git fetch` and `git pull`?**
`fetch` downloads the changes. `pull` downloads them and also merges them.

### Container

**Why a container and not a VM?**
It is fast and I can make it again easily. `setup.sh` uses the same commands for a VM.

**What is the difference?**
A VM has its own kernel. A container uses the kernel of my computer.

**Why does the container need systemd?**
`setup.sh` uses `systemctl`. A normal container runs only one program and has no systemd.

**Why ports 8080 and 2222?**
On my computer, a normal user cannot open ports below 1024. Podman sends 8080 to 80, and 2222 to 22.

## 6. Limits of this project

- There is no HTTPS, because there is no domain name or certificate.
- The app answers one request at a time. This is sufficient for a demo.
- In the container, the disk, memory, and CPU values are from my computer, because a container shares its resources.
- The health check writes warnings to a log. It does not send a message.
- I tested `setup.sh` on containers with Ubuntu 24.04 and 26.04, not on a full VM.
