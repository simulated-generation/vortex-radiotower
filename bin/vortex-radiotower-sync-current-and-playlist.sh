#!/bin/sh
set -eu

APP="vortex-radiotower"
SCRIPT="sync-current-and-playlist"

# ---------- config ----------
CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/$APP/config"

if [ ! -r "$CONFIG_FILE" ]; then
    echo "[$APP] ERROR: config not found: $CONFIG_FILE" >&2
    exit 1
fi

# shellcheck source=/dev/null
. "$CONFIG_FILE"

# ---------- logging ----------
ts() { date '+%Y-%m-%d %H:%M:%S'; }

log() {
    printf '%s [%s:%s] %s\n' "$(ts)" "$APP" "$SCRIPT" "$*" >> "$LOG_FILE"
}

# ---------- checks ----------
[ "$ENABLE_PULL" = "yes" ] || {
    log "Pull disabled by config (ENABLE_PULL=$ENABLE_PULL), exiting"
    exit 0
}

command -v rsync >/dev/null || {
    log "ERROR: rsync not found"
    exit 1
}

mkdir -p "$LOCAL_CURRENT_DIR"

# ---------- sync ----------
log "Starting rsync from $REMOTE_HOST:$REMOTE_CURRENT_DIR"

rsync -a --delete \
    --partial --inplace \
    --human-readable \
    --stats \
    "$REMOTE_USER@$REMOTE_HOST:$REMOTE_CURRENT_DIR/" \
    "$LOCAL_CURRENT_DIR/" >> "$LOG_FILE" 2>&1

log "Rsync completed"

# ---------- playlist ----------
cd "$LOCAL_CURRENT_DIR"

TMP_PLAYLIST="$(mktemp "$LOCAL_CURRENT_DIR/.playlist.tmp.XXXX")"

ls -1 *.flac 2>/dev/null \
    | sort \
    | sed "s|^|file '$HLS_AUDIO_URL_PREFIX/|" \
    | sed "s|\$|'|" \
    > "$TMP_PLAYLIST"

mv "$TMP_PLAYLIST" "$PLAYLIST_FILE"

log "Playlist regenerated: $(wc -l < "$PLAYLIST_FILE") entries"

exit 0

