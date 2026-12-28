#!/bin/sh
# Check that the version is the same everywhere, or set it: scripts/version.sh 1.2.3
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
source=app/version.blood
current=$(sed -n 's/^const APP_VERSION: str = "\(.*\)"$/\1/p' "$source")
if [ $# -gt 0 ]; then
    printf '%s\n' "$1" | grep -Eqx '(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)' || { echo 'Use a version such as 1.2.3.' >&2; exit 1; }
    edit() { sed "$1" "$2" >"$2.new" && cat "$2.new" >"$2" && rm "$2.new"; }
    edit "s/^const APP_VERSION: str = .*/const APP_VERSION: str = \"$1\"/" "$source"
    edit "s/^\( *version: \)\"[^\"]*\"/\1\"$1\"/" app/package.blood
    edit "s/^\( *version: \)\"[^\"]*\"/\1\"$1\"/" tui/package.blood
    edit "/<key>CFBundle.*Version.*<\/key>/s/<string>[^<]*</<string>$1</" assets/Info.plist
    if [ -e README.md ]; then edit "s/gitgraph_[0-9.]*_/gitgraph_$1_/" README.md; fi
    current=$1
fi
package=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' app/package.blood)
terminal=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' tui/package.blood)
short=$(sed -n 's/.*<key>CFBundleShortVersionString<\/key><string>\([^<]*\)<.*/\1/p' assets/Info.plist)
build=$(sed -n 's/.*<key>CFBundleVersion<\/key><string>\([^<]*\)<.*/\1/p' assets/Info.plist)
if [ -z "$current" ] || [ "$package" != "$current" ] || [ "$terminal" != "$current" ] || [ "$short" != "$current" ] || [ "$build" != "$current" ]; then
    echo "Versions differ: app $current, package $package, terminal package $terminal, Info.plist $short ($build). Run scripts/version.sh $current." >&2
    exit 1
fi
printf '%s\n' "$current"
