#!/usr/bin/env bash
# Linux, Godot 4.5.1. No user-data writes outside our private temporary profile.
set -euo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
touch "$tmp/.atelier-qa-temp"
cleanup() { if [[ -d "$tmp" && -f "$tmp/.atelier-qa-temp" ]]; then rm -rf -- "$tmp"; fi; }
trap cleanup EXIT
mkdir -p "$tmp"/{home,data,config,cache}
export HOME="$tmp/home" XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
godot=${GODOT:-godot}
"$godot" --version | grep -q '^4\.5\.1\.' || { echo 'Требуется Godot 4.5.1' >&2; exit 2; }
"$godot" --headless --path "$src/project" --editor --import --quit
"$godot" --headless --fixed-fps 60 --path "$src/project" --script "$src/tests/roam_gait45.gd" -- "$@"
