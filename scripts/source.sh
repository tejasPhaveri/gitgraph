#!/bin/sh
# An allowlist keeps caches, compiler archives, signing output and sample repos out of the ZIP.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd -P)
cd "$root"
mkdir -p dist .build
stage=$(mktemp -d "$root/.build/source.XXXXXXXX")
src="$stage/Switchyard"
mkdir -p "$src/app" "$src/assets/Blood" "$src/scripts" "$src/docs"
cp -p .gitignore README.md Makefile "$src/"
cp -p app/*.blood app/package.lock app/.gitattributes app/.gitignore app/AGENTS.md "$src/app/"
cp -p scripts/blood scripts/*.sh scripts/icon.swift scripts/check-windows.ps1 "$src/scripts/"
cp -p assets/Info.plist assets/Switchyard.icns "$src/assets/"
cp -p assets/Blood/LICENSE assets/Blood/THIRD-PARTY-NOTICES.md assets/Blood/UNICODE-LICENSE.txt "$src/assets/Blood/"
cp -p docs/history.png docs/changes.png docs/worktrees.png "$src/docs/"
ditto -c -k --keepParent --norsrc "$src" "$stage/Switchyard-source.zip"
unzip -tq "$stage/Switchyard-source.zip"
mv "$stage/Switchyard-source.zip" dist/
printf 'Wrote %s/dist/Switchyard-source.zip\n' "$root"
