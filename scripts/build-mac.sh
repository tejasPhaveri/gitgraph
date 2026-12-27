#!/bin/sh
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
cd "$root"
./scripts/version.sh >/dev/null
mkdir -p .build dist
stage=$(mktemp -d "$root/.build/mac.XXXXXXXX")
app="$stage/DAL-gitgraph.app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"
./scripts/blood pkg fetch
./scripts/blood check
./scripts/blood lint
GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null BLOOD_NO_VERDICT_CACHE=1 ./scripts/blood test --engine native --show-output
./scripts/blood build dal_gitgraph.main --release -o "$contents/MacOS/DAL-gitgraph"
cp assets/Info.plist "$contents/"
cp assets/DAL-gitgraph.icns "$contents/Resources/"
cp -R assets/Blood "$contents/Resources/"
plutil -lint "$contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
"$contents/MacOS/DAL-gitgraph" --headless-render "$stage/welcome.png" --frames 1
test -s "$stage/welcome.png"
ditto -c -k --keepParent --norsrc "$app" "$stage/DAL-gitgraph-macOS-arm64.zip"
if [ -e dist/DAL-gitgraph.app ]; then mv dist/DAL-gitgraph.app "$stage/previous.app"; fi
mv "$app" dist/
mv "$stage/DAL-gitgraph-macOS-arm64.zip" dist/
printf 'Built %s/dist/DAL-gitgraph.app\n' "$root"
