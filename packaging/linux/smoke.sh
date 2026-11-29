#!/usr/bin/env bash
# Called inside Xvfb + a private D-Bus session by test-linux.sh.
set -euo pipefail
binary=$1
log=$2
home=$3
export HOME="$home" XDG_CONFIG_HOME="$home/config" XDG_DATA_HOME="$home/data"
export XDG_CACHE_HOME="$home/cache" XDG_STATE_HOME="$home/state" XDG_RUNTIME_DIR="$home/runtime"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
unset WAYLAND_DISPLAY
export WINIT_UNIX_BACKEND=x11 LIBGL_ALWAYS_SOFTWARE=1
pid=''
stop_app() {
    if [[ -n $pid ]]; then
        kill -TERM "$pid" 2>/dev/null || true
        for _ in {1..30}; do
            kill -0 "$pid" 2>/dev/null || break
            sleep 0.1
        done
        if kill -0 "$pid" 2>/dev/null; then kill -KILL "$pid" 2>/dev/null || true; fi
        wait "$pid" 2>/dev/null || true
    fi
}
trap stop_app EXIT
"$binary" > "$log" 2>&1 &
pid=$!
for _ in {1..16}; do
    sleep 0.5
    if ! kill -0 "$pid" 2>/dev/null; then
        cat "$log" >&2
        echo 'Application exited during startup' >&2
        exit 1
    fi
done
if grep -Eiq 'panicked at|error while loading shared libraries|failed to (create|initialize).*renderer' "$log"; then
    cat "$log" >&2
    exit 1
fi
echo 'Startup smoke: process remained alive for 8 seconds under software-rendered X11.'
echo 'This is not interactive, Wayland, hardware-driver, or video-workflow validation.'
