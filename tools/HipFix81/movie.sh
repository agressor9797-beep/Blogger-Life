#!/bin/bash
set -euo pipefail
Q="$(cd "$(dirname "$0")"&&pwd)";K="$(cd "$Q/../../Kitty"&&pwd)";P="$(realpath "$1")";D="$(realpath -m "$2")"; NUM=${3:-93};shift 3
mkdir -p "$D/home"/{data,config,cache,run};chmod 700 "$D/home/run"
export HOME="$D/home" XDG_CONFIG_HOME="$D/home/config" XDG_CACHE_HOME="$D/home/cache" XDG_RUNTIME_DIR="$D/home/run" XDG_DATA_HOME="$D/home/data" XAUTHORITY="$D/home/.Xauthority" DISPLAY="127.0.0.1:$NUM" LP_NUM_THREADS=2 LIBGL_ALWAYS_SOFTWARE=1 vblank_mode=0
touch "$XAUTHORITY";chmod 600 "$XAUTHORITY";xauth -f "$XAUTHORITY" add "$DISPLAY" MIT-MAGIC-COOKIE-1 "$(mcookie)"
Xorg ":$NUM" -noreset -listen tcp -nolisten unix -nolisten local -auth "$XAUTHORITY" -config "$Q/xorg.conf" -logfile "$D/xorg.log" > "$D/fb.log" 2>&1 & xp=$!;trap 'kill "$xp" 2>/dev/null||true' EXIT
for i in {1..30}; do if xdpyinfo >/dev/null 2>&1;then break;fi;sleep .25;done;xdpyinfo >/dev/null
for outfit in "$@"; do mkdir -p "$D/$outfit";export HIP_SKU="$outfit" HIP_OUT="$D/$outfit" HIP_STRIDE=${HIP_STRIDE:-2}
 timeout 500 "$K/tools/Godot_v4.5.1-stable_linux.x86_64" --fixed-fps 60 --display-driver x11 --rendering-method gl_compatibility --resolution 448x496 --audio-driver Dummy --path "$P" --script "$Q/movie.gd" -- --legacy56 > "$D/$outfit/godot.log" 2>&1
 grep HIP_MOVIE_DONE "$D/$outfit/godot.log"
done
