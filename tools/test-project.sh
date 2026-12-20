#!/usr/bin/env bash
# Run from any directory. Never use (or overwrite) the developer's production save.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
G=${GODOT:-godot}
if ! "$G" --version | grep -q '^4\.5\.1\.'; then
  echo 'Godot 4.5.1 is required. Set GODOT=/path/to/godot.' >&2; exit 1
fi
TEMP=$(mktemp -d)
trap 'rm -rf "$TEMP"' EXIT
cd "$ROOT"
mkdir -p "$TEMP"/{config,cache,data,home}
export HOME="$TEMP/home" XDG_CONFIG_HOME="$TEMP/config" XDG_CACHE_HOME="$TEMP/cache"
export GODOT_SILENCE_ROOT_WARNING=1 ATELIER_TEST=1
safe_run() {
  local name=$1; shift
  export XDG_DATA_HOME="$TEMP/data/$name"
  mkdir -p "$XDG_DATA_HOME"
  local cmd=("$G" --headless --path "$ROOT/project" "$@")
  if command -v timeout >/dev/null; then cmd=(timeout 300 "${cmd[@]}"); fi
  "${cmd[@]}" 2>&1 | tee "$TEMP/$name.log"
  if grep -Eq '^(ERROR|SCRIPT ERROR):' "$TEMP/$name.log"; then return 1; fi
}
safe_run import --editor --import --quit
safe_run entry --quit-after 120
if [ "$#" -eq 0 ]; then set -- wardrobe_lookbook gait_handoff batch_fit; fi
for t in "$@"; do
  case "$t" in *[!a-z_0-9]*|'') echo 'Invalid test name' >&2; exit 2;; esac
  test -f "$ROOT/tests/$t.gd"
  safe_run "$t" --script "$ROOT/tests/$t.gd"
  grep -q 'PASS' "$TEMP/$t.log"
done
