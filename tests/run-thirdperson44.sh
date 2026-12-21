#!/usr/bin/env bash
# From the unpacked #44 source: GODOT=/path/to/godot-4.5.1 tests/run-thirdperson44.sh [wide] [shoe=0..4] [leg=0..100]
set -euo pipefail
source_root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
cleanup() { if [[ -d "$tmp" && -f "$tmp/.atelier-qa-temp" ]]; then rm -rf -- "$tmp"; fi; }
touch "$tmp/.atelier-qa-temp"; trap cleanup EXIT
mkdir -p "$tmp"/{home,data,config,cache}
export HOME="$tmp/home" XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
export ATELIER_TEST=1
godot=${GODOT:-godot}
"$godot" --version | grep -q '^4\.5\.1\.' || { echo 'Требуется Godot 4.5.1' >&2; exit 2; }
"$godot" --headless --path "$source_root/project" --editor --import --quit
"$godot" --headless --fixed-fps 60 --path "$source_root/project" --script "$source_root/tests/thirdperson44.gd" -- "$@"
