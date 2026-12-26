#!/usr/bin/env bash
# Local, isolated reconstruction. Never changes the checkout, never publishes or builds an APK.
set -euo pipefail
tool=$(cd "$(dirname "$0")" && pwd); repo=$(cd "$tool/../.." && pwd); source="$repo/blender/PinkCozy"; output=${1:-}
if [[ -z "$output" ]]; then echo "Usage: GODOT=/path/to/godot ./rebuild.sh /path/to/NEW-output-directory" >&2; exit 64; fi
if [[ -e "$output" ]]; then echo "Use a fresh output directory (must not exist)." >&2; exit 65; fi
mkdir -p "$output"; output=$(cd "$output" && pwd)
godot=$(command -v "${GODOT:-godot}"); blender=$(command -v "${BLENDER:-blender}"); mkdir -p "$output/garment" "$output/logs"
"$blender" -b -t 2 -P "$source/Silhouette/style_dress.py" -- "$source/Couture" "$output/garment" > "$output/logs/blender.log"
test -s "$output/garment/hoodie.glb"
python "$tool/make_sheer_feet.py" "$repo/project/data/feet.json" "$output/nylon-feet.json" "$output/logs/nylon-geometry.json"
cp -ar "$repo/project" "$output/project"
cp "$output/garment/hoodie.glb" "$output/project/data/pinkcozy/hoodie.glb"
export HOME="$output/home" XDG_CONFIG_HOME="$output/home/config" XDG_CACHE_HOME="$output/home/cache" XDG_DATA_HOME="$output/home/data"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
"$godot" --headless --path "$output/project" --import > "$output/logs/import.log" 2>&1
"$godot" --headless --path "$output/project" --script "$tool/bake_pinkcozy.gd" -- --legacy56 > "$output/logs/bake-hoodie.log" 2>&1
export PINK_FOOT_SOURCE="$output/nylon-feet.json" PINK_FOOT_MESH="$output/project/data/pinkcozy/nylon-feet.res"
"$godot" --headless --path "$output/project" --script "$tool/bake_sheer_feet.gd" -- --legacy56 > "$output/logs/bake-foot.log" 2>&1
grep 'PINK_COZY_BAKE error=OK' "$output/logs/bake-hoodie.log"
grep 'SHEER_TOE_BAKE .* baked=0' "$output/logs/bake-foot.log"
sha256sum "$output/project/data/pinkcozy/"{hoodie.glb,fitted.res,nylon-feet.res}
