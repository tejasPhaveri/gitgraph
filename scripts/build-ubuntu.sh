#!/bin/sh
# Executed in the toolchain stage of ubuntu.Dockerfile.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
arch=$(dpkg --print-architecture)
version=$(awk -F'"' '/^[[:space:]]*version:/ { print $2; exit }' app/package.blood)
dpkg --validate-version "$version"
case "$arch" in
    amd64) renderer_hash=be0d8270dd9d78e1039eeb413ee21be8a89776a752e56d6b0f57eefbbc2d749c ;;
    arm64) renderer_hash=51d8a711c9a687f824712c42a206800b69f14eff8667a88f2f86936cdef0ebd0 ;;
    *) echo "Unsupported Ubuntu architecture $arch" >&2; exit 1 ;;
esac
renderer=/usr/local/lib/libwgpu_native.so
printf '%s  %s\n' "$renderer_hash" "$renderer" | sha256sum -c -
mkdir -p dist .build
stage=$(mktemp -d "$root/.build/ubuntu.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
pkg="$stage/pkg"
lib="$pkg/usr/lib/dal-gitgraph"
doc="$pkg/usr/share/doc/dal-gitgraph"
exe="$lib/DAL-gitgraph"
mkdir -p "$lib" "$doc" "$pkg/usr/bin" "$pkg/DEBIAN"
./scripts/blood pkg fetch
./scripts/blood check
./scripts/blood lint
GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null BLOOD_NO_VERDICT_CACHE=1 \
    ./scripts/blood test --engine native --show-output --all-errors
./scripts/blood build dal_gitgraph.main --release -o "$exe"

# Do not ship an executable that only implements the headless stubs.
for so in libwgpu_native.so libwayland-client.so.0 libxcb.so.1 libharfbuzz.so.0; do
    patchelf --print-needed "$exe" | grep -Fxq "$so"
done
install -m 644 "$renderer" "$lib/libwgpu_native.so"
patchelf --set-rpath '$ORIGIN' "$exe"
test "$(patchelf --print-rpath "$exe")" = '$ORIGIN'
ln -s ../lib/dal-gitgraph/DAL-gitgraph "$pkg/usr/bin/dal-gitgraph"
install -Dm644 assets/DAL-gitgraph.png "$pkg/usr/share/icons/hicolor/256x256/apps/dal-gitgraph.png"
install -Dm644 assets/dal-gitgraph.desktop "$pkg/usr/share/applications/dal-gitgraph.desktop"
desktop-file-validate "$pkg/usr/share/applications/dal-gitgraph.desktop"
# Minimal Ubuntu images discard most of /usr/share/doc but preserve copyright.
cat > "$doc/copyright" <<'END'
DAL-gitgraph is distributed by DevAccel Labs.
Source: https://github.com/DevAccel-Labs/DAL-gitgraph
Blood 0.0.23 (https://github.com/anomalyco/blood)
wgpu-native v29.0.1.1 (https://github.com/gfx-rs/wgpu-native)
END
for notice in assets/Blood/LICENSE assets/Blood/THIRD-PARTY-NOTICES.md assets/Blood/UNICODE-LICENSE.txt \
              assets/wgpu-native/LICENSE.MIT assets/wgpu-native/LICENSE.APACHE; do
    printf '\n--- %s ---\n\n' "${notice#assets/}" >> "$doc/copyright"
    cat "$notice" >> "$doc/copyright"
done
size=$(du -sk "$pkg/usr" | cut -f1)
cat > "$pkg/DEBIAN/control" <<END
Package: dal-gitgraph
Version: $version
Section: devel
Priority: optional
Architecture: $arch
Maintainer: Tejas Haveri <206373931+tejasPhaveri@users.noreply.github.com>
Installed-Size: $size
Depends: git (>= 2.39), ca-certificates, libc6 (>= 2.39), libgcc-s1, libwayland-client0, libxcb1, libxcb-randr0, libxkbcommon0, libfontconfig1, libfreetype6, libharfbuzz0b, fonts-dejavu-core, libvulkan1, mesa-vulkan-drivers, xdg-utils, zenity
Recommends: gh
Homepage: https://github.com/DevAccel-Labs/DAL-gitgraph
Description: Desktop Git client with graphical history
 Inspect branch history, search every commit, review diffs, manage branches
 and open GitHub pull requests using the system Git executable.
END
deb="dal-gitgraph_${version}_${arch}.deb"
dpkg-deb --root-owner-group -Zxz -z5 --build "$pkg" "$stage/$deb"
mv "$stage/$deb" dist/
printf 'Built %s/dist/%s\n' "$root" "$deb"
