#!/bin/sh
# Update an older build to the one in dist/, then try to fool it.
# Needs `make mac` and `scripts/release.sh --local` first. Nothing outside .build and dist changes.
#   scripts/verify-update-mac.sh          update to dist/feed
#   scripts/verify-update-mac.sh --old    only build the older version, into dist/old
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
mkdir -p .build
stage=$(mktemp -d "$root/.build/update.XXXXXXXX")
zip=dist/old/DAL-gitgraph-0.0.1.zip
if [ "${1:-}" = --old ] || [ ! -s "$zip" ]; then
    old="$stage/old"
    mkdir -p "$old/.build" dist/old
    cp -R app tui assets scripts "$old/"
    ln -s "$root/.build/toolchain" "$old/.build/toolchain"
    "$old/scripts/version.sh" 0.0.1
    ditto dist/DAL-gitgraph.app "$old/DAL-gitgraph.app"
    "$old/scripts/blood" build dal_gitgraph.main --release -o "$old/DAL-gitgraph.app/Contents/MacOS/DAL-gitgraph"
    cp "$old/assets/Info.plist" "$old/DAL-gitgraph.app/Contents/"
    codesign --force --sign - --timestamp=none "$old/DAL-gitgraph.app"
    ditto -c -k --keepParent --norsrc "$old/DAL-gitgraph.app" "$zip"
fi
if [ "${1:-}" = --old ]; then exit 0; fi
version=$(jq -r .version dist/feed/update.json)
app="$stage/Applications/DAL-gitgraph.app"
mkdir -p "$stage/Applications" "$stage/home" "$stage/new"
ditto -x -k "$zip" "$stage/Applications"
ditto -x -k dist/feed/DAL-gitgraph-macOS-arm64.zip "$stage/new"
ditto "$app" "$stage/original.app"
exe="$app/Contents/MacOS/DAL-gitgraph"
export HOME="$stage/home"
expect() { test "$("$exe" --version)" = "DAL-gitgraph $1"; }
refuse() {
    if "$exe" --self-update --update-feed "$stage/bad" 2>"$stage/error"; then echo "Accepted $1." >&2; exit 1; fi
    expect 0.0.1
    codesign --verify --deep --strict "$app"
    printf 'Refused %s: %s\n' "$1" "$(cat "$stage/error")"
}
fresh() { rm -rf "$stage/bad"; cp -R dist/feed "$stage/bad"; }
expect 0.0.1
fresh; sed -i '' "s/\"$version\"/\"99.0.0\"/" "$stage/bad/update.json"; refuse 'an edited description'
fresh; rm "$stage/bad/update.json.sig"; refuse 'an unsigned update'
fresh; printf x >>"$stage/bad/DAL-gitgraph-macOS-arm64.zip"; refuse 'a longer download'
fresh; printf x | dd of="$stage/bad/DAL-gitgraph-macOS-arm64.zip" bs=1 seek=5000 conv=notrunc 2>/dev/null; refuse 'a damaged download'
fresh; chmod 555 "$stage/Applications"; refuse 'a folder it cannot write to'; chmod 755 "$stage/Applications"
"$exe" --self-update --update-feed dist/feed
expect "$version"
codesign --verify --deep --strict "$app"
cmp "$exe" "$stage/new/DAL-gitgraph.app/Contents/MacOS/DAL-gitgraph"
"$exe" --self-update --update-feed dist/feed | grep -q 'is up to date'

# Again through the window: it presses its own button, closes, and the new version opens.
rm -rf "$app"
mv "$stage/original.app" "$app"
"$exe" --smoke-update --update-feed "$root/dist/feed"
expect "$version"
pid=
n=0
while [ -z "$pid" ] && [ "$n" -lt 100 ]; do sleep 0.1; n=$((n+1)); pid=$(pgrep -f "^$exe" || true); done
test -n "$pid" || { echo 'The new version did not open.' >&2; exit 1; }
sleep 2
kill -0 "$pid"
kill "$pid"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$app" || true
printf 'Updated 0.0.1 to %s and reopened it, in %s\n' "$version" "$stage"
