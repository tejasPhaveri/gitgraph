#!/bin/sh
# Run as an unprivileged user in a clean Ubuntu image with the .deb installed.
set -eu
# Seconds for each launch. An emulated processor needs far more: make ubuntu LIMIT=1200.
limit=${LIMIT:-90}
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export HOME="$scratch/home" XDG_RUNTIME_DIR="$scratch/run" XDG_CONFIG_HOME="$scratch/config"
export TMPDIR="$scratch"
mkdir -m 700 "$HOME" "$XDG_RUNTIME_DIR"
exe=$(command -v dal-gitgraph)
test -x "$exe"
dpkg --verify dal-gitgraph >"$scratch/verification"
if [ -s "$scratch/verification" ]; then cat "$scratch/verification"; exit 1; fi
notice=/usr/share/doc/dal-gitgraph/copyright
grep -Fq 'Copyright (c) 2026 Anomaly' "$notice"
grep -Fq 'Copyright (c) 2021 The gfx-rs developers' "$notice"
test -x /usr/bin/zenity
test -x /usr/bin/xdg-open
test -s /usr/share/icons/hicolor/256x256/apps/dal-gitgraph.png
test -s /usr/share/applications/dal-gitgraph.desktop
# Ask the loader to resolve the installed launcher itself. ldd on a symlink
# can incorrectly treat /usr/bin as the binary's $ORIGIN.
LD_TRACE_LOADED_OBJECTS=1 "$exe" >"$scratch/shared"
if grep -q 'not found' "$scratch/shared"; then cat "$scratch/shared"; exit 1; fi
grep -Fq 'libwgpu_native.so => /usr/lib/dal-gitgraph/libwgpu_native.so' "$scratch/shared"
repo=$("$root/scripts/sample.sh")
git -C "$repo" status -z --porcelain=v2 >"$scratch/before"
git -C "$repo" show-ref >"$scratch/refs"
render() {
    name=$1
    shift
    began=$(date +%s)
    timeout "$limit" "$exe" "$@" --width 1024 --height 674 --headless-render "$scratch/$name.png" --frames 1 >"$scratch/$name.log"
    test -s "$scratch/$name.png"
    grep -q 'saved PNG: .* (ok)' "$scratch/$name.log"
    printf 'Rendered %s after %s s\n' "$name" "$(($(date +%s) - began))"
}
render welcome
render history --repo "$repo/../Guide" --repo "$repo"
render details --repo "$repo" --commit 2
render branches --repo "$repo" --panel branches
render menu --repo "$repo" --panel remote
render settings --repo "$repo" --panel settings
render split --repo "$repo" --commit 1 --panel split
render shortcuts --repo "$repo" --panel help
xvfb-run -a timeout "$limit" "$exe" --repo "$repo" --smoke-window --width 940 --height 590
echo 'X11 window passed.'
# Use a standalone Wayland compositor, with no X display to fall back to.
unset DISPLAY
export WAYLAND_DISPLAY=gitgraph-test
weston --backend=headless-backend.so --socket="$WAYLAND_DISPLAY" --idle-time=0 \
    --width=1440 --height=900 --log="$scratch/weston.log" &
weston_pid=$!
trap 'kill "$weston_pid" 2>/dev/null || true; wait "$weston_pid" 2>/dev/null || true; rm -rf "$scratch"' EXIT
n=0
until [ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]; do
    n=$((n+1))
    if [ "$n" -ge "$((limit * 2))" ]; then cat "$scratch/weston.log"; exit 1; fi
    sleep 0.1
done
timeout "$limit" "$exe" --repo "$repo" --smoke-window --width 940 --height 590
echo 'Wayland window passed.'
git -C "$repo" status -z --porcelain=v2 >"$scratch/after"
git -C "$repo" show-ref >"$scratch/refs-after"
cmp "$scratch/before" "$scratch/after"
cmp "$scratch/refs" "$scratch/refs-after"
test ! -e "$XDG_CONFIG_HOME/DAL-gitgraph/session.json"
printf 'Verified installed package on %s without changing the repository or session.\n' "$(dpkg --print-architecture)"
