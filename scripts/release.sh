#!/bin/sh
# Publish the packages in dist/ as a GitHub release that installed apps can update to.
# Build them first: `make mac source` here, `make ubuntu` for amd64 and arm64 on Linux, and
# scripts/build-windows.ps1 on Windows. The signing key stays in this Mac's keychain.
#   scripts/release.sh --local              only sign what is in dist/, to test updates
#   scripts/release.sh NOTES.md             make a draft to look over
#   scripts/release.sh --publish            offer that draft to everyone
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
repo=DevAccel-Labs/DAL-gitgraph
version=$(./scripts/version.sh)
tag="v$version"
if [ "${1:-}" = --publish ]; then
    exec gh release edit "$tag" --repo "$repo" --draft=false --latest
fi
notes=${1:?Give a file with the release notes.}
if [ "$notes" != --local ]; then
    test -s "$notes"
    test -z "$(git status --porcelain)" || { echo 'Commit your changes first.' >&2; exit 1; }
fi
stage=$(mktemp -d "$root/.build/release.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT

# System, then file. Only these take part in updates.
payloads="macos-arm64 DAL-gitgraph-macOS-arm64.zip
linux-amd64 dal-gitgraph_${version}_amd64.deb
linux-arm64 dal-gitgraph_${version}_arm64.deb
windows-x64 DAL-gitgraph-Windows-x64.exe"
printf '%s\n' "$payloads" | while read -r system name; do
    if [ "$notes" = --local ] && [ ! -e "dist/$name" ]; then continue; fi
    test -s "dist/$name" || { echo "dist/$name is missing." >&2; exit 1; }
    jq -n --arg system "$system" --arg name "$name" --argjson size "$(stat -f %z "dist/$name")" \
        --arg sha256 "$(shasum -a 256 "dist/$name" | cut -d' ' -f1)" '{$system, $name, $size, $sha256}'
done >"$stage/files"
[ "$notes" = --local ] || test "$(jq -s length "$stage/files")" = 4
found=$(unzip -p dist/DAL-gitgraph-macOS-arm64.zip DAL-gitgraph.app/Contents/Info.plist | plutil -extract CFBundleShortVersionString raw -)
test "$found" = "$version" || { echo "The Mac package is version $found." >&2; exit 1; }

jq -s --arg version "$version" '{app: "DAL-gitgraph", version: $version, files: .}' "$stage/files" >"$stage/update.json"
key() { security find-generic-password -s dal-gitgraph-update-signing -w; }
public=$(key | swift scripts/sign.swift public)
grep -Fq "\"$public\"" app/version.blood || { echo 'The app trusts a different signing key.' >&2; exit 1; }
key | swift scripts/sign.swift sign "$stage/update.json" >"$stage/update.json.sig"

if [ "$notes" = --local ]; then
    mkdir -p dist/feed
    jq -r '.files[].name' "$stage/update.json" | while read -r name; do cp "dist/$name" dist/feed/; done
    cp "$stage/update.json" "$stage/update.json.sig" dist/feed/
    echo 'Signed the packages in dist/feed.'
    exit 0
fi

cp dist/DAL-gitgraph-macOS-arm64.zip dist/DAL-gitgraph-source.zip dist/dal-gitgraph_"$version"_*.deb \
    dist/DAL-gitgraph-Windows-x64.exe dist/DAL-gitgraph-Windows-x64-Setup.exe "$stage/"
rm "$stage/files"
(cd "$stage" && shasum -a 256 ./*.zip ./*.deb ./*.exe | sed 's| \./| |' >SHA256SUMS.txt)
mkdir -p "dist/release-$version"
cp "$stage"/* "dist/release-$version/"
gh release create "$tag" --repo "$repo" --draft --target "$(git rev-parse HEAD)" --title "DAL-gitgraph $version" --notes-file "$notes" "$stage"/*
printf 'Draft %s is ready. Test it, then run scripts/release.sh --publish.\n' "$tag"
