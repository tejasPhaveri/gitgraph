#!/bin/sh
# Try the terminal app as an unprivileged user on a system without a display:
#   scripts/verify-tui.sh PROGRAM
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null TMPDIR="$scratch" HOME="$scratch/home"
export TERM=xterm-256color XDG_CONFIG_HOME="$scratch/config"
mkdir -m 700 "$HOME"
exe="$scratch/dal-gitgraph-tui"
install -m 755 "${1:?Give the program to try.}" "$exe"
repo=$("$root/scripts/sample.sh")
git -C "$repo" status -z --porcelain=v2 >"$scratch/before"
git -C "$repo" show-ref >"$scratch/refs"
shows() {
    keys=$1 text=$2
    "$exe" --repo "$repo" --render 120x36 --press "$keys" >"$scratch/frame"
    grep -Fq "$text" "$scratch/frame" || { echo "No “$text” after ${keys:-start}:" >&2; cat "$scratch/frame" >&2; exit 1; }
    echo "Drew “$text”."
}
shows '' 'Tune the scale bar for short distances'
shows Enter 'Files 1'
shows Enter,Tab,Down,Enter 'Unified'
shows m 'Cherry Pick'
shows B 'Filter Branches'
shows '?' 'Keyboard shortcuts'
# A live session in a pseudo-terminal: move, open a commit, quit.
(sleep 3; printf 'j\r'; sleep 2; printf q; sleep 2) |
    timeout 60 script -qec "stty rows 30 cols 110; '$exe' --no-session '$repo'" "$scratch/live" >/dev/null
grep -aq 'Committer' "$scratch/live"
# It hands the terminal back the way it was.
grep -aqF "$(printf '\033[?1049l')" "$scratch/live"
git -C "$repo" status -z --porcelain=v2 >"$scratch/after"
git -C "$repo" show-ref >"$scratch/refs-after"
cmp "$scratch/before" "$scratch/after"
cmp "$scratch/refs" "$scratch/refs-after"
test ! -e "$XDG_CONFIG_HOME/DAL-gitgraph-tui"
echo 'Verified the terminal app without changing the repository or a session.'
