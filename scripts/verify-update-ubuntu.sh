#!/bin/sh
# Update an older package to the one in dist/feed inside a clean Ubuntu container.
#   scripts/verify-update-ubuntu.sh amd64
#   scripts/verify-update-ubuntu.sh amd64 --old    only build the older version, into dist/old
# Needs Docker, and the signed files from `scripts/release.sh --local` in dist/feed.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
arch=${1:?Choose amd64 or arm64.}
old="dist/old/dal-gitgraph_0.0.1_$arch.deb"
old_tui="dist/old/dal-gitgraph-tui-linux-$arch"
if [ ! -s "$old" ] || [ ! -s "$old_tui" ]; then
    mkdir -p .build
    stage=$(mktemp -d "$root/.build/old.XXXXXXXX")
    cp -R app tui assets scripts Makefile .dockerignore "$stage/"
    "$stage/scripts/version.sh" 0.0.1
    make -C "$stage" ubuntu ARCH="$arch"
    mkdir -p dist/old
    cp "$stage/dist/dal-gitgraph_0.0.1_$arch.deb" "$old"
    cp "$stage/dist/dal-gitgraph-tui-linux-$arch" "$old_tui"
fi
if [ "${2:-}" = --old ]; then exit 0; fi
version=$(jq -r .version dist/feed/update.json)
test -s "dist/feed/dal-gitgraph_${version}_$arch.deb"
docker run --rm --platform "linux/$arch" -v "$root/dist:/dist:ro" -e version="$version" -e arch="$arch" ubuntu:24.04 sh -euc '
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends "/dist/old/dal-gitgraph_0.0.1_$arch.deb" xvfb procps >/dev/null
exe=/usr/lib/dal-gitgraph/DAL-gitgraph
expect() { test "$("$exe" --version)" = "DAL-gitgraph $1"; }
refuse() {
    if "$exe" --self-update --update-feed /tmp/bad 2>/tmp/error; then echo "Accepted $1." >&2; exit 1; fi
    expect 0.0.1
    echo "Refused $1: $(cat /tmp/error)"
}
fresh() { rm -rf /tmp/bad; cp -R /dist/feed /tmp/bad; }
expect 0.0.1
fresh; sed -i "s/\"$version\"/\"99.0.0\"/" /tmp/bad/update.json; refuse "an edited description"
fresh; rm /tmp/bad/update.json.sig; refuse "an unsigned update"
fresh; printf x >>"/tmp/bad/dal-gitgraph_${version}_$arch.deb"; refuse "a longer download"
Xvfb :9 -screen 0 1400x900x24 >/dev/null 2>&1 &
sleep 2
DISPLAY=:9 timeout 300 "$exe" --smoke-update --update-feed /dist/feed
expect "$version"
dpkg --verify dal-gitgraph
n=0
until pgrep -f "^$exe" >/dev/null; do n=$((n+1)); [ "$n" -lt 100 ] || { echo "The new version did not open." >&2; exit 1; }; sleep 0.1; done
"$exe" --self-update --update-feed /dist/feed | grep -q "is up to date"
echo "Updated 0.0.1 to $version on $arch and reopened it."
'

# The release before the terminal app has no file for it.
if [ ! -s "dist/feed/dal-gitgraph-tui-linux-$arch" ]; then echo 'This release has no terminal app.'; exit 0; fi
docker run --rm --platform "linux/$arch" -v "$root/dist:/dist:ro" -e version="$version" -e arch="$arch" ubuntu:24.04 sh -euc '
export HOME=/root
mkdir -p /root/bin
exe=/root/bin/dal-gitgraph-tui
install -m 755 "/dist/old/dal-gitgraph-tui-linux-$arch" "$exe"
expect() { test "$("$exe" --version)" = "DAL-gitgraph $1"; }
expect 0.0.1
cp -R /dist/feed /tmp/bad
printf x >>"/tmp/bad/dal-gitgraph-tui-linux-$arch"
if "$exe" --self-update --update-feed /tmp/bad 2>/tmp/error; then echo "Accepted a longer download." >&2; exit 1; fi
expect 0.0.1
echo "Refused a longer download: $(cat /tmp/error)"
"$exe" --self-update --update-feed /dist/feed
expect "$version"
test -x "$exe" && test ! -e "$exe.new"
"$exe" --self-update --update-feed /dist/feed | grep -q "is up to date"
echo "Updated the terminal app from 0.0.1 to $version on $arch."
'
