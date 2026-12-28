#!/bin/sh
# An allowlist keeps caches, compiler archives, signing output and sample repos out of the ZIP.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
mkdir -p dist .build
stage=$(mktemp -d "$root/.build/source.XXXXXXXX")
src="$stage/DAL-gitgraph"
mkdir -p "$src/app/native" "$src/tui" "$src/assets/Blood" "$src/scripts" "$src/docs"
cp -p .gitattributes .gitignore .dockerignore LICENSE README.md Makefile "$src/"
cp -p app/*.blood app/package.lock app/.gitattributes app/.gitignore app/AGENTS.md "$src/app/"
cp -p app/native/*.[cm] "$src/app/native/"
cp -p tui/*.blood tui/package.lock "$src/tui/"
cp -p scripts/blood scripts/*.sh scripts/ubuntu.Dockerfile scripts/*.swift scripts/*.ps1 scripts/*.iss "$src/scripts/"
cp -p assets/Info.plist assets/DAL-gitgraph.icns assets/DAL-gitgraph.png assets/dal-gitgraph.desktop "$src/assets/"
mkdir -p "$src/assets/wgpu-native"
cp -p assets/wgpu-native/LICENSE.* "$src/assets/wgpu-native/"
cp -p assets/Blood/LICENSE assets/Blood/THIRD-PARTY-NOTICES.md assets/Blood/UNICODE-LICENSE.txt "$src/assets/Blood/"
cp -p docs/history.png docs/details.png docs/terminal.png docs/*.md "$src/docs/"
ditto -c -k --keepParent --norsrc "$src" "$stage/DAL-gitgraph-source.zip"
unzip -tq "$stage/DAL-gitgraph-source.zip"
mv "$stage/DAL-gitgraph-source.zip" dist/
printf 'Wrote %s/dist/DAL-gitgraph-source.zip\n' "$root"
