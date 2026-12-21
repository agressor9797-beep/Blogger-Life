#!/bin/sh
# Execute exported Android assets in Godot (desktop); no Android runtime or physical-device claim.
# Usage: GODOT=/path/to/godot tools/check-packed45.sh path.apk tests/thirdperson44.gd tests/roam_gait45.gd
set -eu
[ "$#" -eq 3 ] || { printf '%s\n' 'Usage: check-packed45.sh build.apk tests/thirdperson44.gd tests/roam_gait45.gd' >&2; exit 64; }
BASE=$(cd "$(dirname "$0")/.." && pwd)
APK=$(realpath "$1"); TEST=$(realpath "$2"); GAIT=$(realpath "$3"); G=$(command -v "${GODOT:-godot}")
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo "Use official Godot 4.5.1" >&2; exit 1 ;; esac
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
python3 - "$APK" "$BASE/project" <<'PY'
from pathlib import Path, PurePosixPath
import zipfile, sys, hashlib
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
    required={'thirdperson.gd','thirdperson_room.gd','thirdperson_hud.gd','thirdperson_walk.gd','captured_gait.gd','data/one_walk_accad.json','sole_profiles.gd','walk.gd','stage.gd','editor.gd'}
    if d:=required-matched: raise ValueError(f'Absent: {d}')
    print(f'{len(matched)} source scripts, shaders and JSON files match the APK.')
    for f in ('project.binary','assets.sparsepck','thirdperson_walk.gd'):
        print(f'{f} SHA256:',hashlib.sha256((bundle/f).read_bytes()).hexdigest())
PY
cd pack
export ATELIER_TEST=1
unset GAIT45_TRACE
run() (
 shape="$1"; h="$TMP/$shape"; mkdir -p "$h/data" "$h/conf" "$h/cache"
 export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/conf" XDG_CACHE_HOME="$h/cache"
 case "$shape" in
  boot) set -- --quit-after 10 ;;
  gait-shoes) set -- --fixed-fps 60 --script "$GAIT" ;;
  gait-bare) set -- --fixed-fps 60 --script "$GAIT" -- bare ;;
  *) set -- --fixed-fps 60 --script "$TEST" -- "$shape" ;;
 esac
 if ! "$G" --headless --path "$PWD" --main-pack "$PWD/assets.sparsepck" "$@" >"$h/test.log" 2>&1; then cat "$h/test.log" >&2; exit 1;fi
 if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$h/test.log"; then cat "$h/test.log" >&2; exit 1;fi
 case "$shape" in
  boot) printf '%s\n' 'Default packaged entry point started without script errors.' ;;
  gait-*) grep -E '^RESULT PASS' "$h/test.log"; grep -E '^GAIT45 ' "$h/test.log" ;;
  *) grep -E '^RESULT [0-9]+ passed; 0 failed' "$h/test.log" ;;
 esac
)
jobs=''
for shape in boot gait-shoes gait-bare default wide; do
 (run "$shape") >"$TMP/$shape.out" 2>&1 &
 jobs="$jobs $!"
done
failed=0
for id in $jobs; do wait "$id" || failed=1; done
for shape in boot gait-shoes gait-bare default wide; do
 printf '\n[%s]\n' "$shape"; cat "$TMP/$shape.out"
done
exit "$failed"
