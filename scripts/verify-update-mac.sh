#!/bin/sh
# Update an older build to the one in dist/, then try to fool it.
# Needs `make mac` and `scripts/release.sh --local` first. Nothing outside .build changes.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
version=$(./scripts/version.sh)
stage=$(mktemp -d "$root/.build/update.XXXXXXXX")
old="$stage/old"
mkdir -p "$old/.build" "$stage/Applications" "$stage/home"
cp -R app assets scripts "$old/"
ln -s "$root/.build/toolchain" "$old/.build/toolchain"
"$old/scripts/version.sh" 0.0.1
app="$stage/Applications/DAL-gitgraph.app"
ditto dist/DAL-gitgraph.app "$app"
"$old/scripts/blood" build dal_gitgraph.main --release -o "$app/Contents/MacOS/DAL-gitgraph"
cp "$old/assets/Info.plist" "$app/Contents/"
codesign --force --sign - --timestamp=none "$app"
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
cmp "$exe" dist/DAL-gitgraph.app/Contents/MacOS/DAL-gitgraph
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
