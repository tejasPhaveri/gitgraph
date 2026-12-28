#!/bin/sh
# Run the compiler on the terminal app: scripts/tui.sh check, test, build and so on.
# The compiler reads only a package's own files, so this first gathers them in .build/tui:
# everything in tui/, and the files in app/ that draw nothing. Edit the originals, not the copies.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
shared="actions choices colors columns compare diff file_tree fold git graph jobs linux
preferences pulls repository session state syntax update updater updates version"
stage="$root/.build/tui"
mkdir -p "$stage"
wanted=" package.lock "
put() {
    wanted="$wanted$(basename "$1") "
    cmp -s "$1" "$stage/$(basename "$1")" || cp "$1" "$stage/"
}
for name in $shared; do put "$root/app/$name.blood"; done
for file in "$root"/tui/*.blood; do put "$file"; done
if [ -e "$root/tui/package.lock" ]; then put "$root/tui/package.lock"; fi
for file in "$stage"/*.blood; do
    case "$wanted" in *" $(basename "$file") "*) ;; *) rm "$file" ;; esac
done
BLOOD_DIR="$stage" "$root/scripts/blood" "$@"
# `pkg lock` and `pkg update` write the lock beside the copies.
if [ "${1:-}" = pkg ] && [ -e "$stage/package.lock" ]; then cp "$stage/package.lock" "$root/tui/package.lock"; fi
