#!/usr/bin/env bash
# Use a private Godot X11 test profile. No real clipboard or saves.
set -euo pipefail
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
godot=${GODOT57_BIN:-godot}
project=${BED57_PROJECT:-$PWD/project}
width=${1:-1280}
display=${2:-138}
[[ "$width" == 1280 || "$width" == 1600 ]] || exit 2
if [[ -n "${BED57_RUN_BASE:-}" ]]; then
 base="$BED57_RUN_BASE"
else
 base=/tmp/atelier-bed-qa
fi
mkdir -p "$base"
isolated=$(mktemp -d "$base/run.XXXXXX")
mkdir -p "$isolated"/{home,data,cache,config}
export HOME="$isolated/home" XDG_DATA_HOME="$isolated/data" XDG_CACHE_HOME="$isolated/cache" XDG_CONFIG_HOME="$isolated/config"
export ATELIER_BED_QA=1 ATELIER_BED_WIDTH="$width"
export LIBGL_ALWAYS_SOFTWARE=1
params=(--display-driver x11 --audio-driver Dummy --disable-render-loop --resolution "${width}x720" --fixed-fps 60 --path "$project" --script "$here/bed_gui.gd")
run_and_validate() {
 local rc=0 log="$isolated/runtime.log"
 "$@" >"$log" 2>&1 || rc=$?
 cat "$log"
 if (( rc )); then return "$rc"; fi
 grep -q '^BED_QA_RESULT .* 0 failures' "$log" && ! grep -q 'SCRIPT ERROR' "$log"
}
if command -v xvfb-run > /dev/null; then
 run_and_validate timeout 260 xvfb-run -a -s '-screen 0 1700x900x24' "$godot" "${params[@]}"
else
 auth="$isolated/auth"
 touch "$auth"
 xauth -f "$auth" add "127.0.0.1:$display" MIT-MAGIC-COOKIE-1 "$(mcookie)"
 modeline='74.50 1280 1344 1472 1664 720 723 728 748'
 if [[ "$width" == 1600 ]]; then modeline='95.00 1600 1624 1664 1760 720 723 728 748'; fi
 cat > "$isolated/xorg.conf" <<EOS
Section "Device"
 Identifier "DummyCard"
 Driver "dummy"
 VideoRam 32768
EndSection
Section "Monitor"
 Identifier "DummyMonitor"
 HorizSync 30-90
 VertRefresh 50-75
 Modeline "${width}x720" $modeline +hsync -vsync
EndSection
Section "Screen"
 Identifier "DummyScreen"
 Device "DummyCard"
 Monitor "DummyMonitor"
 DefaultDepth 24
 SubSection "Display"
  Depth 24
  Modes "${width}x720"
 EndSubSection
EndSection
EOS
 /usr/lib/xorg/Xorg ":$display" -noreset -listen tcp -nolisten local -nolisten unix -auth "$auth" -config "$isolated/xorg.conf" -logfile "$isolated/xorg.log" >"$isolated/xorg.out" 2>&1 &
 pid=$!
 trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true' EXIT
 export DISPLAY="127.0.0.1:$display" XAUTHORITY="$auth"
 for i in {1..50}; do
  if xdpyinfo >/dev/null 2>&1; then break; fi
  if ! kill -0 "$pid"; then cat "$isolated/xorg.out"; exit 1; fi
  sleep .15
 done
 if ! xdpyinfo >/dev/null 2>&1; then cat "$isolated/xorg.out"; exit 1; fi
 run_and_validate timeout 260 "$godot" "${params[@]}"
fi
