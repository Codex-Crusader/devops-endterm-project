# Troubleshooting

I caused two failures on purpose. I also found one real problem. The server is the podman container from the README.

## Failure 1: the app is stopped

**Break it**

```
$ systemctl stop webapp
```

**Symptom** (on my computer)

```
$ curl -i http://localhost:8080/health
HTTP/1.1 502 Bad Gateway
```

The health check also finds it:

```
2026-12-18 09:17:37 WARNING: App does not respond on /health
```

**Diagnose**

nginx answers, so the network and nginx work. A 502 error means that nginx cannot get an answer from the app.

```
$ systemctl status webapp
Active: inactive (dead) since Fri 2026-12-18 09:17:36 UTC; 1s ago

$ tail -1 /var/log/nginx/error.log
connect() failed (111: Connection refused) while connecting to upstream ... "http://127.0.0.1:8000/health"
```

`ss -tln` also shows that nothing listens on port 8000.

**Fix**

```
$ systemctl start webapp
$ curl http://localhost:8080/health
OK
```

## Failure 2: the firewall blocks port 80

Podman sends `localhost:8080` around the container firewall. Thus, I sent the test requests from the container network to the container IP address, `10.88.0.3`:

```
podman unshare --rootless-netns curl -m 5 http://10.88.0.3/health
```

**Break it**

```
$ ufw deny 80/tcp
```

**Symptom** (from the container network)

```
curl: (28) Connection timed out after 5000 milliseconds
```

**Diagnose**

Ping works, so the server is on and the network works.

```
$ ping -c 2 10.88.0.3
2 packets transmitted, 2 received, 0% packet loss
```

On the server, the app works. Thus, something blocks the traffic from outside.

```
$ curl http://localhost/health
OK

$ ufw status
80/tcp                     DENY        Anywhere
```

**Fix**

```
$ ufw allow 80/tcp
```

From the container network, `curl` shows `OK` again.

## Real problem: cron did not run

**Symptom:** After the first setup, the health log had no new lines.

**Diagnose**

```
$ systemctl is-active cron
inactive
```

In a container, a new package does not start its service.

**Fix:** I added `systemctl enable --now cron` to `setup.sh`. Then cron wrote to the log every 5 minutes.

## What I learned

- A 502 error means that nginx works but the app does not.
- A timeout means that a firewall can be the cause.
- The health check runs on the server, so it cannot find a firewall problem.
