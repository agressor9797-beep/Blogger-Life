#!/usr/bin/env bash
# Optional: reconstruct the Couture V6 sewing study used as input by Silhouette.
set -euo pipefail
tool=$(cd "$(dirname "$0")" && pwd); repo=$(cd "$tool/../.." && pwd); source="$repo/blender/PinkCozy"; output=${1:-}
if [[ -z "$output" || -e "$output" ]]; then echo "Usage: ./rebuild_couture_pattern.sh /path/to/NEW-output-directory" >&2; exit 64; fi
mkdir -p "$output";output=$(cd "$output" && pwd);mkdir -p "$output/project/data/pinkcozy" "$output/garment"
for path in "$repo/project/data"/*; do key=$(basename "$path"); [[ "$key" == pinkcozy || "$key" == one.glb ]] && continue; ln -s "$path" "$output/project/data/$key"; done
zstd -dq --patch-from="$repo/project/data/one.glb" "$source/Calibration/one73.3-reference.zst" -o "$output/project/data/one.glb"
echo "ec44e3e2f3e963ba635e69229dc1f58564cf93d4906274f5e9aac987a1f038b7  $output/project/data/one.glb" | sha256sum -c
cp "$source/Calibration/original-73.3-fit-gauge.glb" "$output/project/data/pinkcozy/hoodie.glb"
cp "$source/Couture/sleeve-cloth.json" "$output/garment/"
"${BLENDER:-blender}" -b -t 2 -P "$source/Couture/build_hoodie.py" -- "$output/project" "$output/garment" "$source/Materials/game"
