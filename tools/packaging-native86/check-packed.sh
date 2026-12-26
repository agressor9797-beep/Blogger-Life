#!/bin/sh
set -eu
if [ "$#" -ne 2 ]; then echo "usage: GODOT=/.../Godot_4.5.1 $0 signed.apk qa-new-empty-dir" >&2;exit 1;fi
H=$(cd "$(dirname "$0")" && pwd); mkdir "$2";Q=$(cd "$2" && pwd)
case "$("$GODOT" --version)" in 4.5.1.stable.official.*) ;; *) echo 'Use Godot 4.5.1' >&2;exit 1;;esac
export XDG_DATA_HOME="$Q/data" XDG_CONFIG_HOME="$Q/config" XDG_CACHE_HOME="$Q/cache";mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
python3 "$H/recover_pack.py" "$1" "$Q/game.zip" >"$Q/recover.log"
"$GODOT" --headless --main-pack "$Q/game.zip" --script "$H/boot86.gd" >"$Q/boot.log" 2>&1
grep 'BOOT_UI_RESULT checks=31 failures=0 resumed=false' "$Q/boot.log"
"$GODOT" --headless --main-pack "$Q/game.zip" --script "$H/boot86.gd" -- --resume-fixture >"$Q/resume.log" 2>&1
grep 'BOOT_UI_RESULT checks=25 failures=0 resumed=true' "$Q/resume.log"
