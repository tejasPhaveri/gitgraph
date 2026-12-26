#!/bin/sh
# Test what a user receives, including permissions and signatures after extraction.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
archive="$root/dist/DAL-gitgraph-macOS-arm64.zip"
test -s "$archive"
mkdir -p .build
stage=$(mktemp -d "$root/.build/check-mac.XXXXXXXX")
unzip -tq "$archive"
ditto -x -k "$archive" "$stage"
app="$stage/DAL-gitgraph.app"
exe="$app/Contents/MacOS/DAL-gitgraph"
test -x "$exe"
plist="$app/Contents/Info.plist"
plutil -lint "$plist"
for key in CFBundleName CFBundleDisplayName CFBundleExecutable CFBundleIconFile; do
    test "$(plutil -extract "$key" raw "$plist")" = "DAL-gitgraph"
done
test -s "$app/Contents/Resources/DAL-gitgraph.icns"
codesign --verify --strict --deep --verbose=2 "$app"
lipo -verify_arch arm64 "$exe"
cmp "$exe" "$root/dist/DAL-gitgraph.app/Contents/MacOS/DAL-gitgraph"
otool -L "$exe" | awk 'NR > 1 && $1 !~ /^\/(usr\/lib|System\/Library)\// { print "Unexpected dependency", $1; bad = 1 } END { exit bad }'
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
repo=$(TMPDIR="$stage" ./scripts/sample.sh)
git -C "$repo" status -z --porcelain=v2 >"$stage/before"
git -C "$repo" show-ref >"$stage/refs-before"
mkdir "$stage/screens"
render() {
    name=$1; shift
    png="$stage/screens/$name.png"
    "$exe" "$@" --headless-render "$png" --frames 1 > "$stage/$name.log"
    test -s "$png"
    grep -q 'saved PNG: .* (ok)' "$stage/$name.log"
    printf 'Rendered %s\n' "$name"
}
render welcome --width 1100 --height 700
render history --repo "$repo/../Waypoint QA" --repo "$repo/../Guide" --repo "$repo"
render inspector --repo "$repo" --commit 2
render changes --repo "$repo" --changes
render trees --repo "$repo" --worktrees --width 940 --height 590
render branch --repo "$repo" --panel branch --width 940 --height 590
render branches --repo "$repo" --panel branches --width 940 --height 590
render menu --repo "$repo" --panel repository --width 940 --height 590
render search --repo "$repo" --panel search --width 940 --height 590
render tree-menu --repo "$repo" --worktrees --panel tree --width 940 --height 590
render add-tree --repo "$repo" --panel worktree
render projects --repo "$repo/../Guide" --repo "$repo" --panel projects
render help --repo "$repo" --panel help
render minimum --repo "$repo/../Waypoint QA" --repo "$repo/../Guide" --repo "$repo" --width 940 --height 590 --changes
if command -v timeout >/dev/null; then
    timeout 25 "$exe" --smoke-window --repo "$repo" --width 940 --height 590
else
    "$exe" --smoke-window --repo "$repo" --width 940 --height 590
fi
git -C "$repo" status -z --porcelain=v2 >"$stage/after"
git -C "$repo" show-ref >"$stage/refs-after"
cmp "$stage/before" "$stage/after"
cmp "$stage/refs-before" "$stage/refs-after"
printf 'Verified the app, live window and repository state. Renders are in %s/screens\n' "$stage"
