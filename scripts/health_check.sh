#!/bin/bash
# Checks disk, memory, CPU and the app. Writes the results to a log file.

LOG=/opt/webapp/logs/health.log
URL=http://localhost/health
LIMIT=80   # warn at this percentage

# Stop with an error if the log file is not writable
if ! touch "$LOG"; then
    echo "ERROR: Cannot write to $LOG. Run: sudo -u webapp $0"
    exit 1
fi

log() {
    echo "$(date '+%F %T') $1" | tee -a "$LOG"
}

check() {
    if [ "$2" -ge "$LIMIT" ]; then
        log "WARNING: $1 is at $2%"
    else
        log "OK: $1 is at $2%"
    fi
}

disk=$(df --output=pcent / | tail -1 | tr -dc '0-9')
memory=$(free | awk '/^Mem:/ {print int($3 / $2 * 100)}')
cpu=$(vmstat 1 2 | tail -1 | awk '{print 100 - $15}')   # column 15 is idle time

check "Disk" "$disk"
check "Memory" "$memory"
check "CPU" "$cpu"

if curl -fs --max-time 5 "$URL" > /dev/null; then
    log "OK: App responds on /health"
else
    log "WARNING: App does not respond on /health"
fi
