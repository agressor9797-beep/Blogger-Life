#!/bin/bash
set -eu
Q=$(cd "$(dirname "$0")";pwd);P=$(realpath "$1");O=$(realpath -m "$2");G=$(realpath "$3")
mkdir -p "$O" "$O/home"
export HOME="$O/home" XDG_CACHE_HOME="$O/home/cache" XDG_DATA_HOME="$O/home/data" XDG_CONFIG_HOME="$O/home/config" FIT40_DIR="$O" LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=1
id=$((3500+RANDOM%550))
/usr/lib/xorg/Xorg :$id -config /etc/X11/xorg.conf -logfile "$O/Xorg.log" -nolisten local -nolisten unix -listen tcp -ac -noreset -novtswitch > "$O/Xorg_stdout" 2>&1 &
pid=$!;trap 'kill "$pid" 2>/dev/null || true' EXIT
export DISPLAY="127.0.0.1:$id"
for i in {1..80};do xdpyinfo >/dev/null 2>&1 && break;sleep .15;done
"$G" --audio-driver Dummy --rendering-method gl_compatibility --resolution 320x180 --path "$P" --script "$Q/../tests/upper_fit40.gd" > "$O/godot.log" 2>&1
test -f "$O/index.json"
OPENBLAS_NUM_THREADS=1 blender -b -t 1 --python-exit-code 1 -P "$Q/upper_cross40.py" -- "$O" > "$O/cross.log" 2>&1
