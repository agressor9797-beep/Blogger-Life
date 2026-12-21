#!/bin/sh
# Runs Godot's REAL Android-exported resource bundle on desktop; not a device launch.
# Usage: GODOT=/path/to/godot tools/check-packed44.sh path.apk tests/thirdperson44.gd
set -eu
[ "$#" -eq 2 ] || { printf '%s\n' 'Usage: check-packed44.sh build.apk tests/thirdperson44.gd' >&2; exit 64; }
BASE=$(cd "$(dirname "$0")/.." && pwd)
APK=$(realpath "$1"); TEST=$(realpath "$2"); G=$(command -v "${GODOT:-godot}")
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo "Use official Godot 4.5.1" >&2; exit 1 ;; esac
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
python3 - "$APK" "$BASE/project" <<'PY'
from pathlib import Path, PurePosixPath
import zipfile, sys
apk, source=map(Path,sys.argv[1:]); bundle=Path('pack')
with zipfile.ZipFile(apk) as z:
    bad=z.testzip()
    if bad: raise ValueError(f'Bad ZIP CRC: {bad}')
    matched=set()
    for i in z.infolist():
        p=PurePosixPath(i.filename)
        if p.is_absolute() or '..' in p.parts: raise ValueError(f'Unexpected path: {p}')
        if i.is_dir() or p.parts[:1]!=('assets',): continue
        rel=p.relative_to('assets'); target=bundle/rel; b=z.read(i)
        target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(b)
        if rel.suffix in ('.gd','.gdshader','.gdshaderinc','.json'):
            if (source/rel).read_bytes()!=b: raise ValueError(f'APK differs from source: {rel}')
            matched.add(str(rel))
    required={'thirdperson.gd','thirdperson_room.gd','thirdperson_hud.gd','thirdperson_walk.gd','captured_gait.gd','data/one_walk_accad.json','sole_profiles.gd','stage.gd','editor.gd'}
    if d:=required-matched: raise ValueError(f'Absent: {d}')
    print(f'{len(matched)} source scripts, shaders and JSON files match the APK.')
PY
cd pack
export ATELIER_TEST=1
for shape in boot default wide; do
 h="$TMP/$shape"; mkdir -p "$h/data" "$h/conf" "$h/cache"
 export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/conf" XDG_CACHE_HOME="$h/cache"
 if [ "$shape" = boot ]; then set -- --quit-after 10; else
   set -- --fixed-fps 60 --script "$TEST" -- "$shape"
 fi
 if ! "$G" --headless --path "$PWD" --main-pack "$PWD/assets.sparsepck" "$@" >"$h/test.log" 2>&1; then cat "$h/test.log" >&2; exit 1;fi
 if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$h/test.log"; then cat "$h/test.log" >&2;exit 1;fi
 if [ "$shape" != boot ];then grep -E '^RESULT [0-9]+ passed; 0 failed' "$h/test.log";fi
done
