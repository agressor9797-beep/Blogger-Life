#!/bin/bash
set -eu
Q="$(cd "$(dirname "$0")"&&pwd)";K="$Q/../../Kitty";P="$(realpath "$1")";D="$(realpath -m "$2")";shift 2
for t in "$@"; do O="$D/$t";mkdir -p "$O"/{data,config,cache};export HOME="$O" XDG_CONFIG_HOME="$O/config" XDG_CACHE_HOME="$O/cache" XDG_DATA_HOME="$O/data" KITTY_QA_DUMP="$O" KITTY_QA_PROFILE=${HIP_PROFILE:-normal} HIP_SKU="$t"
timeout 120 "$K/tools/Godot_v4.5.1-stable_linux.x86_64" --headless --fixed-fps 60 --path "$P" --script "$Q/dump.gd" -- --legacy56 > "$O/run.log" 2>&1
grep KITTY_QA_EXPORT "$O/run.log"; done
