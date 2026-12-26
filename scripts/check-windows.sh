#!/bin/sh
# Compile the app's Blood modules for the Microsoft ABI on the Mac build host.
# Windows SDK headers, native C compilation, linking and runtime require a separate check.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
mkdir -p .build
stage=$(mktemp -d "$root/.build/check-windows.XXXXXXXX")
target=x86_64-pc-windows-msvc
./scripts/blood pkg fetch
./scripts/blood build dal_gitgraph.main --emit ir --target "$target" -o "$stage/ir"
grep -Fxq "entry: dal_gitgraph.main" "$stage/ir/MANIFEST.txt"
grep -Fxq "target: $target" "$stage/ir/MANIFEST.txt"
for src in d3d12_win.c text_win.c shell_win.c uia_win.c desktop_win.c; do
    grep -q "/win/$src " "$stage/ir/MANIFEST.txt"
done
mkdir "$stage/obj"
clang=$(xcrun --find clang)
count=0
for f in "$stage"/ir/*.ll; do
    file_name=$(basename "$f" .ll)
    out="$stage/obj/$file_name.obj"
    "$clang" --target="$target" -Wno-override-module -c -x ir "$f" -o "$out"
    file -b "$out" | grep -q 'amd64 COFF'
    count=$((count + 1))
done
test "$count" -gt 0
printf 'Compiled %d Windows x64 COFF objects in %s/obj\n' "$count" "$stage"
printf 'Native UI compilation, linking and a Windows run are still unverified.\n'
