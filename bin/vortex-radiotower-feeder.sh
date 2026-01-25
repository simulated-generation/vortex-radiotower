#!/bin/sh
set -eu

IN_DIR="/var/lib/vortex-radiotower/current"
FIFO="/var/lib/vortex-radiotower/audio.fifo"

log() { printf '%s [%s] %s\n' "$(date -Iseconds)" "$1" "$2"; }

log INFO "Starting audio feeder"

while :; do
    for f in "$IN_DIR"/*.flac; do
        [ -f "$f" ] || continue

        log INFO "Feeding $(basename "$f")"
        cat "$f" > "$FIFO"
        rm -f "$f"
    done

    sleep 1
done
