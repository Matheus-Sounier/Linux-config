#!/bin/bash
set -euo pipefail

AWWW="${AWWW:-$HOME/.cargo/bin/awww}"
AWWW_DAEMON="${AWWW_DAEMON:-$HOME/.cargo/bin/awww-daemon}"
AWWW_DAEMON_NAME="$(basename "$AWWW_DAEMON")"
DIR="$HOME/dotfiles/wallpaper_anime"
CACHE="$HOME/.cache/wallpapers_list"
LOG="$HOME/.cache/wallpaper_front.log"
LAST_IMG_FILE="$HOME/.cache/wallpaper_last_img"
mkdir -p "$HOME/.cache"

log() {
    echo "[$(date '+%F %T')] $*" | tee -a "$LOG" >&2
}

if [ ! -d "$DIR" ]; then
    log "Error: directory $DIR does not exist."
    exit 1
fi

ensure_awww_daemon() {
    if ! command -v "$AWWW_DAEMON" >/dev/null 2>&1; then
        log "Error: '$AWWW_DAEMON' was not found in PATH."
        return 1
    fi
    if ! pgrep -x "$AWWW_DAEMON_NAME" >/dev/null 2>&1; then
        log "Starting $AWWW_DAEMON..."
        "$AWWW_DAEMON" --quiet >/dev/null 2>&1 &
    fi
    return 0
}

check_awww() {
    if ! command -v "$AWWW" >/dev/null 2>&1; then
        log "Error: '$AWWW' was not found in PATH."
        return 1
    fi
    ensure_awww_daemon || return 1
    if [ -z "${WAYLAND_DISPLAY:-}" ]; then
        log "Warning: WAYLAND_DISPLAY is not set yet."
        return 1
    fi
    if [ -z "${XDG_RUNTIME_DIR:-}" ]; then
        log "Warning: XDG_RUNTIME_DIR is not set yet."
        return 1
    fi
    for attempt in $(seq 1 10); do
        if "$AWWW" query >>"$LOG" 2>&1; then
            return 0
        fi
        log "awww is not ready yet (attempt $attempt/10)."
        sleep 5
    done
    log "Error: could not connect to the awww daemon."
    return 1
}

apply_image() {
    local IMG="$1"
    if ! check_awww; then
        return 1
    fi
    log "Applying wallpaper: $IMG"
    if ! "$AWWW" img "$IMG" \
        --transition-type "grow" \
        --transition-duration 2 \
        --transition-pos 0.925,0.977 \
        --transition-bezier .43,1.19,1,.4 \
        --transition-fps 60 >>"$LOG" 2>&1; then
        log "Failed to apply wallpaper with awww. See $LOG for details."
        return 1
    fi
    echo "$IMG" > "$LAST_IMG_FILE"
}

next_image() {
    if [ ! -f "$CACHE" ] || [ ! -s "$CACHE" ]; then
        find "$DIR" -maxdepth 1 -type f \( -name "*.jpg" -o -name "*.png" -o -name "*.gif" -o -name "*.webp" \) | shuf > "$CACHE"
    fi
    local IMG
    IMG=$(head -n 1 "$CACHE")
    tail -n +2 "$CACHE" > "$CACHE.tmp" && mv "$CACHE.tmp" "$CACHE"
    echo "$IMG"
}

set_wallpaper() {
    local IMG
    IMG=$(next_image)
    if [ -z "$IMG" ]; then
        log "No images found in $DIR."
        return 1
    fi
    apply_image "$IMG"
}

watch_monitor_events() {
    local sock="${XDG_RUNTIME_DIR:-}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock"
    # Wait briefly for the event socket to appear.
    for i in $(seq 1 20); do
        [ -S "$sock" ] && break
        sleep 1
    done
    if [ ! -S "$sock" ]; then
        log "Warning: Hyprland event socket not found; monitor watcher disabled."
        return
    fi
    log "Monitor watcher listening on $sock"
    socat -U - UNIX-CONNECT:"$sock" | while read -r line; do
        case "$line" in
            monitoradded*|monitorremoved*)
                log "Event detected: $line; reapplying wallpaper."
                sleep 2  # Allow the output to stabilize.
                if [ -f "$LAST_IMG_FILE" ]; then
                    apply_image "$(cat "$LAST_IMG_FILE")" || true
                else
                    set_wallpaper || true
                fi
                ;;
        esac
    done
}

watch_monitor_events &

# awww shows a black color (no image) when an output is reconfigured,
# e.g. Hyprland applies the monitor scale after awww-daemon started.
reapply_if_blank() {
    if "$AWWW" query 2>/dev/null | grep -q "displaying: color" && [ -f "$LAST_IMG_FILE" ]; then
        log "Blank wallpaper detected; reapplying."
        apply_image "$(cat "$LAST_IMG_FILE")" || true
    fi
}

# Rotate the wallpaper every 20 minutes, checking every 30s for a blank screen.
while true; do
    if set_wallpaper; then
        for _ in $(seq 1 40); do
            sleep 30
            reapply_if_blank
        done
    else
        log "Retrying in 30 seconds."
        sleep 30
    fi
done