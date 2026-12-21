#!/usr/bin/env bash
set -euo pipefail
w=$(cd "$(dirname "$0")/../.." && pwd)
q=$(mktemp -d)
export HOME="$q" XDG_DATA_HOME="$q/data" XDG_CONFIG_HOME="$q/config" XDG_CACHE_HOME="$q/cache" QA57_SCENE="${QA57_SCENE:-$w/evidence/audio57/scene.json}"
mkdir -p "$q/data" "$q/config" "$q/cache" "$(dirname "$QA57_SCENE")"
godot="${GODOT:-$w/../Tools57/Godot_v4.5.1-stable_linux.x86_64}"
timeout 150 "$godot" --headless --audio-driver Dummy --resolution 1280x720 --fixed-fps 60 --path "$w/project" --script "$w/tests/57/scene.gd" >"${QA57_SCENE%.json}.log" 2>&1 || { tail -35 "${QA57_SCENE%.json}.log";exit 2; }
if grep -E '^SCRIPT ERROR|^SHADER ERROR' "${QA57_SCENE%.json}.log"; then exit 6; fi
tail -4 "${QA57_SCENE%.json}.log"
