#!/bin/sh
# Print release=true when the version in this checkout is newer than the published one.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
version=$(./scripts/version.sh)
# Before the first release there is none to compare with.
published=$(gh release list --exclude-drafts --json tagName,isLatest --jq '[.[] | select(.isLatest)][0].tagName // "v0.0.0"')
published=${published#v}
echo "This is $version. The published version is $published." >&2
if [ "$version" = "$published" ]; then echo release=false; exit 0; fi
newest=$(printf '%s\n%s\n' "$version" "$published" | sort -V | tail -n 1)
[ "$newest" = "$version" ] || { echo "Version $version is older than the published $published." >&2; exit 1; }
test -s "docs/releases/$version.md" || { echo "Write the release notes in docs/releases/$version.md." >&2; exit 1; }
echo release=true
