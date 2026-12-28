#!/bin/sh
# Test and build the terminal app for Linux. Executed in the toolchain stage of ubuntu.Dockerfile.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64) arch=arm64 ;;
    *) echo "Unsupported architecture $(uname -m)" >&2; exit 1 ;;
esac
version=$(./scripts/version.sh)
exe="$root/dist/dal-gitgraph-tui-linux-$arch"
mkdir -p dist
./scripts/tui.sh pkg fetch
./scripts/tui.sh check
./scripts/tui.sh lint
GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null BLOOD_NO_VERDICT_CACHE=1 \
    ./scripts/tui.sh test --engine native --show-output --all-errors
./scripts/tui.sh build dal_gitgraph.main --release -o "$exe"
test "$("$exe" --version)" = "DAL-gitgraph $version"

# A server has the C library and little else, so nothing more may creep in.
needed=$(patchelf --print-needed "$exe")
echo "Needs: $(echo $needed)"
if printf '%s\n' "$needed" | grep -Evx 'lib(c|m|dl|pthread|rt|gcc_s)\.so\.[0-9]+|ld-linux-.*'; then
    echo 'The terminal app needs a library that servers may not have.' >&2; exit 1
fi
echo "C library: $(grep -aoE 'GLIBC_2\.[0-9]+' "$exe" | sort -Vu | tail -n 1) or newer"
printf 'Built %s\n' "$exe"
