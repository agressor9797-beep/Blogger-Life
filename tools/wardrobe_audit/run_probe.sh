#!/bin/bash
set -eu
Q=$(cd "$(dirname "$0")";pwd)
P=$(realpath "$1"); O=$(realpath -m "$2")
mkdir -p "$O" "$O/home"
G=${GODOT:-godot}
export HOME="$O/home" XDG_CACHE_HOME="$O/home/cache" XDG_DATA_HOME="$O/home/data" XDG_CONFIG_HOME="$O/home/config" AUDIT_DIR="$O" LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=1
id=$((4100+RANDOM%900))
/usr/lib/xorg/Xorg :$id -config /etc/X11/xorg.conf -logfile "$O/Xorg.log" -nolisten local -nolisten unix -listen tcp -ac -noreset -novtswitch > "$O/Xorg_stdout" 2>&1 &
pid=$!;trap 'kill "$pid" 2>/dev/null || true' EXIT
export DISPLAY="127.0.0.1:$id"
for i in {1..80};do xdpyinfo >/dev/null 2>&1 && break;sleep .15;done
"$G" --audio-driver Dummy --rendering-method gl_compatibility --resolution 320x180 --path "$P" --script "$Q/wardrobe_probe.gd" 2>&1 | tee "$O/godot.log"
