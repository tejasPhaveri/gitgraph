#!/bin/sh
# This runs inside the disposable Ubuntu build image. The pinned UI package
# resolves WebGPU headers and libraries in /usr/local.
set -eu
case "$(uname -m)" in
    x86_64) sha=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a ;;
    aarch64) sha=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a ;;
    *) echo 'Unsupported Ubuntu architecture' >&2; exit 1 ;;
esac
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cd "$stage"
curl -fsSL --retry 3 "https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-$(uname -m)-release.zip" -o wgpu.zip
printf '%s  wgpu.zip\n' "$sha" | sha256sum -c -
unzip -q wgpu.zip 'include/webgpu/*.h' 'lib/libwgpu_native.so'
install -d /usr/local/include/webgpu /usr/local/lib
install -m 644 include/webgpu/*.h /usr/local/include/webgpu/
install -m 644 lib/libwgpu_native.so /usr/local/lib/
ldconfig
