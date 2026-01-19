#!/bin/sh
set -eu

CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/vortex-radiotower/config"

[ -f "$CONFIG_FILE" ] || {
    echo "ERROR: config file not found: $CONFIG_FILE" >&2
    exit 1
}

# shellcheck source=/dev/null
. "$CONFIG_FILE"

log() {
    printf '%s [%s] %s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" \
        "$1" \
        "$2" >&2
}

[ "${RADIOTOWER_ENABLE_PLAYLIST:-0}" = "1" ] || {
    log INFO "Playlist generation disabled"
    exit 0
}

CUR_DIR="$RADIOTOWER_CURRENT_DIR"
OUT_FILE="$RADIOTOWER_PLAYLIST_FILE"
PREFIX="$RADIOTOWER_CONTAINER_AUDIO_PREFIX"

[ -d "$CUR_DIR" ] || {
    log ERROR "Current directory does not exist: $CUR_DIR"
    exit 1
}

TMP_FILE="$(mktemp "${OUT_FILE}.tmp.XXXXXX")"

log INFO "Generating playlist from $CUR_DIR"

# Generate playlist atomically
find "$CUR_DIR" -maxdepth 1 -type f -name '*.flac' \
    | sort \
    | while read -r f; do
        printf "file '%s/%s'\n" "$PREFIX" "$(basename "$f")"
      done > "$TMP_FILE"

if [ ! -s "$TMP_FILE" ]; then
    log WARN "Generated playlist is empty"
fi

mv "$TMP_FILE" "$OUT_FILE"
log INFO "Playlist written to $OUT_FILE"

