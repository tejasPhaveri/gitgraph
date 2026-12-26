#!/bin/sh
# A real throwaway repository for local walkthroughs and render tests. No network.
set -eu
base=$(mktemp -d "${TMPDIR:-/tmp}/dal-gitgraph-sample.XXXXXXXX")
base=$(cd "$base" && pwd -P)
trap 'echo "Sample files are in $base" >&2' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_COMMON_DIR
git init -q --bare -b main "$base/remote.git"
git init -q -b main "$base/Waypoint"
cd "$base/Waypoint"
git config user.name 'Mira Chen'
git config user.email 'mira@example.invalid'
git remote add origin "$base/remote.git"
n=0
stamp() {
    n=$((n+1))
    when=$(printf '2026-12-%02dT14:20:00-06:00' "$n")
    export GIT_AUTHOR_DATE="$when" GIT_COMMITTER_DATE="$when"
    case $((n%4)) in
      0) export GIT_AUTHOR_NAME='Eli Park' ;;
      1) export GIT_AUTHOR_NAME='Mira Chen' ;;
      2) export GIT_AUTHOR_NAME='Nora James' ;;
      3) export GIT_AUTHOR_NAME='Arun Shah' ;;
    esac
    export GIT_AUTHOR_EMAIL='author@example.invalid'
}
record() {
    stamp
    printf '%s\n' "$1" >> "notes/$n.txt"
    git add -A
    git commit -qm "$1"
}
merge_branch() {
    stamp
    git merge -q --no-ff "$1" -m "$2"
}
mkdir -p notes src tests docs
printf '# Waypoint\n\nA route planner for cyclists.\n' > README.md
record 'Start the route planner'
record 'Store saved places locally'
cat > src/map.ts <<'TS'
export const settings = {
  units: 'mi',
  zoom: 14,
  showLabels: true,
  terrain: false,
};

export function scaleLabel(meters: number) {
  const miles = meters / 1609.344;
  return miles.toFixed(1) + ' mi';
}
TS
record 'Set default map controls'
git tag v0.8.0
git switch -qc feat/elevation
record 'Calculate climb totals from samples'
record 'Add an elevation chart to the route card'
git switch -q main
record 'Keep map focus when a pin moves'
merge_branch feat/elevation 'Merge elevation profiles'
git switch -qc fix/offline
record 'Reuse downloaded tiles while offline'
record 'Retry interrupted downloads'
git switch -q main
record 'Preserve the selected route on reload'
merge_branch fix/offline 'Merge offline tile support'
git tag v0.9.0
git push -qu origin main
git switch -qc feat/route-search
record 'Index trail names by region'
record 'Highlight nearby trails in results'
git switch -q main
git switch -qc docs/quickstart
record 'Document offline map setup'
git switch -q main
record 'Restore the last viewport on launch'
merge_branch feat/route-search 'Merge location search'
git push -q origin feat/route-search
git branch qa
git worktree add -q "$base/Waypoint QA" qa
git worktree add -q "$base/Guide" docs/quickstart
record 'Tune the scale bar for short distances'
printf 'Sidebar sketch\n' > docs/sidebar.md
git stash push -qu -m 'Sidebar layout sketch'
mkdir -p docs tests
printf '# Waypoint\n\nA route planner for cyclists and hikers.\n' > README.md
printf 'Use the saved places list to plan a route.\n' > docs/routes.md
sed 's/zoom: 14/zoom: 13/' src/map.ts > src/new-map.ts
mv src/new-map.ts src/map.ts
git add README.md docs/routes.md src/map.ts
cat > src/map.ts <<'TS'
export const settings = {
  units: 'km',
  zoom: 13,
  showLabels: true,
  terrain: true,
  showContours: true,
};

export function scaleLabel(meters: number) {
  if (meters < 1000) {
    return Math.round(meters) + ' m';
  }
  return (meters / 1000).toFixed(1) + ' km';
}
TS
printf 'test("includes nearby trails", () => {});\n' > tests/nearby.test.ts
printf '%s\n' "$base/Waypoint"
