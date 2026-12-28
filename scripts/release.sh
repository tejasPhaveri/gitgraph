#!/bin/sh
# Sign the packages in dist/ and publish them as a release that installed apps can update to.
# .github/workflows/release.yml runs these steps. The key comes from SIGNING_KEY there, and
# from the keychain on the release owner's Mac.
#   scripts/release.sh --local      sign whatever is in dist/ into dist/feed, to test updates
#   scripts/release.sh --sign       the same, but every package must be there
#   scripts/release.sh --draft      upload dist/feed as a draft and compare it with the original
#   scripts/release.sh --publish    offer that draft to everyone
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
export GH_REPO=DevAccel-Labs/DAL-gitgraph
version=$(./scripts/version.sh)
tag="v$version"
packages="DAL-gitgraph-macOS-arm64.zip DAL-gitgraph-source.zip DAL-gitgraph-Windows-x64.exe
DAL-gitgraph-Windows-x64-Setup.exe dal-gitgraph_${version}_amd64.deb dal-gitgraph_${version}_arm64.deb
dal-gitgraph-tui-linux-amd64 dal-gitgraph-tui-linux-arm64"
mode=${1:-}
case "$mode" in
--publish)
    ./scripts/plan-release.sh | grep -qx release=true
    exec gh release edit "$tag" --draft=false --latest ;;
--draft)
    test -z "$(git status --porcelain)" || { echo 'Commit your changes first.' >&2; exit 1; }
    ./scripts/plan-release.sh | grep -qx release=true
    cd dist/feed
    test "$(jq -r .version update.json)" = "$version"
    jq -r '.files[] | "\(.sha256)  \(.name)"' update.json | shasum -a 256 -c -
    # shellcheck disable=SC2086
    shasum -a 256 $packages >SHA256SUMS.txt
    if [ "$(gh release view "$tag" --json isDraft --jq .isDraft 2>/dev/null)" != true ]; then
        gh release create "$tag" --draft --target "$(git rev-parse HEAD)" --title "DAL-gitgraph $version" \
            --notes-file "$root/docs/releases/$version.md"
    fi
    # shellcheck disable=SC2086
    gh release upload "$tag" --clobber $packages update.json update.json.sig SHA256SUMS.txt
    check=$(mktemp -d)
    gh release download "$tag" --dir "$check"
    for name in $packages update.json update.json.sig SHA256SUMS.txt; do cmp "$name" "$check/$name"; done
    test "$(ls "$check" | wc -l)" -eq 11
    echo "Draft $tag matches what was signed."
    exit 0 ;;
--sign) for name in $packages; do test -s "dist/$name" || { echo "dist/$name is missing." >&2; exit 1; }; done ;;
--local) ;;
*) echo 'Choose --local, --sign, --draft or --publish.' >&2; exit 1 ;;
esac
mkdir -p .build
stage=$(mktemp -d "$root/.build/release.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT

# System, then file. Only these take part in updates.
payloads="macos-arm64 DAL-gitgraph-macOS-arm64.zip
linux-amd64 dal-gitgraph_${version}_amd64.deb
linux-arm64 dal-gitgraph_${version}_arm64.deb
linux-amd64-tui dal-gitgraph-tui-linux-amd64
linux-arm64-tui dal-gitgraph-tui-linux-arm64
windows-x64 DAL-gitgraph-Windows-x64.exe"
printf '%s\n' "$payloads" | while read -r system name; do
    if [ "$mode" = --local ] && [ ! -e "dist/$name" ]; then continue; fi
    test -s "dist/$name" || { echo "dist/$name is missing." >&2; exit 1; }
    jq -n --arg system "$system" --arg name "$name" --argjson size "$(stat -f %z "dist/$name")" \
        --arg sha256 "$(shasum -a 256 "dist/$name" | cut -d' ' -f1)" '{$system, $name, $size, $sha256}'
done >"$stage/files"
found=$(unzip -p dist/DAL-gitgraph-macOS-arm64.zip DAL-gitgraph.app/Contents/Info.plist | plutil -extract CFBundleShortVersionString raw -)
test "$found" = "$version" || { echo "The Mac package is version $found." >&2; exit 1; }

jq -s --arg version "$version" '{app: "DAL-gitgraph", version: $version, files: .}' "$stage/files" >"$stage/update.json"
key() {
    if [ -n "${SIGNING_KEY:-}" ]; then printf '%s\n' "$SIGNING_KEY"
    else security find-generic-password -s dal-gitgraph-update-signing -w; fi
}
public=$(key | swift scripts/sign.swift public)
grep -Fq "\"$public\"" app/version.blood || { echo 'The app trusts a different signing key.' >&2; exit 1; }
key | swift scripts/sign.swift sign "$stage/update.json" >"$stage/update.json.sig"

rm -rf dist/feed
mkdir -p dist/feed
jq -r '.files[].name' "$stage/update.json" | while read -r name; do cp "dist/$name" dist/feed/; done
cp "$stage/update.json" "$stage/update.json.sig" dist/feed/
echo 'Signed the packages in dist/feed.'
