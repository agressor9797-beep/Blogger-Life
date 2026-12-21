#!/bin/sh
# Test Android-exported Godot assets on desktop. This is not a phone/emulator test.
set -eu
[ "$#" -eq 1 ] || { printf '%s\n' 'Usage: check-packed48.sh build.apk' >&2; exit 64; }
BASE=$(cd "$(dirname "$0")/.." && pwd)
APK=$(realpath "$1"); TEST="$BASE/tests/apk-apartment48.gd"; G=$(command -v "${GODOT:-godot}")
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo "Use official Godot 4.5.1" >&2; exit 1 ;; esac
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
python3 - "$APK" "$BASE/project" <<'PY'
from pathlib import Path, PurePosixPath
import zipfile, sys, hashlib, re
apk, source=map(Path,sys.argv[1:]); bundle=Path('pack')
with zipfile.ZipFile(apk) as z:
    bad=z.testzip()
    if bad: raise ValueError(f'Bad ZIP CRC: {bad}')
    matched=set()
    names=set(z.namelist())
    if 'assets/apartment.gd' in names: raise ValueError('Old apartment script is still exposed in the package')
    if not {'lib/arm64-v8a/libgodot_android.so','lib/armeabi-v7a/libgodot_android.so'}.issubset(names): raise ValueError('missing Android ABIs')
    remap='assets/data/atelier_room/apartment46.glb.import'
    if remap not in names: raise ValueError('missing apartment46 furniture scene remap')
    imported=re.search(rb'^path="res://([^"]+)"',z.read(remap),re.MULTILINE)
    if not imported or 'assets/'+imported.group(1).decode() not in names:
        raise ValueError('missing imported furnished apartment scene')
    print('New furnished scene present:', imported.group(1).decode())
    manifest=z.read('AndroidManifest.xml')
    def has(v):return v.encode() in manifest or v.encode('utf-16le') in manifest
    if not has('com.bloggerlife.atelier.thirdperson48') or has('android.permission.INTERNET'):
        raise ValueError('unexpected package or Android Internet permission')
    for i in z.infolist():
        p=PurePosixPath(i.filename)
        if p.is_absolute() or '..' in p.parts: raise ValueError(f'Unexpected path: {p}')
        if i.is_dir() or p.parts[:1]!=('assets',): continue
        rel=p.relative_to('assets'); target=bundle/rel; b=z.read(i)
        target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(b)
        if rel.suffix in ('.gd','.gdshader','.gdshaderinc','.json'):
            if (source/rel).read_bytes()!=b: raise ValueError(f'APK differs from source: {rel}')
            matched.add(str(rel))
    required={'thirdperson.gd','thirdperson_room.gd','thirdperson_hud.gd','thirdperson_walk.gd','captured_gait.gd','apartment46_finish.gdshader','apartment46_desk.gd','data/one_walk_accad.json','sole_profiles.gd','stage.gd','editor.gd'}
    required |= {'locomotion48.gd','mocap_pose48.gd'} | {f'data/mocap48/walk{i:02d}.json' for i in range(1,6)}
    if d:=required-matched: raise ValueError(f'Absent: {d}')
    bank = sorted(f for f in matched if f.startswith('data/mocap48/'))
    print(f'{len(bank)} full mocap clips included in the exported bank.')
    for f in ('locomotion48.gd','mocap_pose48.gd','data/mocap48/walk01.json'):
        print(f'{f} SHA256:',hashlib.sha256((bundle/f).read_bytes()).hexdigest())
    print(f'{len(matched)} source scripts, shaders and JSON files match the APK.')
    for f in ('project.binary','assets.sparsepck','thirdperson_room.gd','thirdperson.gd','editor.gd'):
        print(f'{f} SHA256:',hashlib.sha256((bundle/f).read_bytes()).hexdigest())
PY
cd pack
export ATELIER_TEST=1
unset ATELIER46_PRESERVE_FIXTURE GAIT48_TRACE
cases='boot default wide'
if [ "${APK48_FULL:-0}" = 1 ]; then
 GAIT_TEST=$(realpath "${APK48_GAIT_TEST:-$BASE/tests/gait48.gd}")
 ROOM_TEST=$(realpath "${APK48_ROOM_TEST:-$BASE/tests/apartment48_regression.gd}")
 test -f "$GAIT_TEST"; test -f "$ROOM_TEST"
 cases="$cases gait gait-bare full full-wide"
fi
run() (
 shape="$1"; h="$TMP/$shape"; mkdir -p "$h/data" "$h/conf" "$h/cache"
 export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/conf" XDG_CACHE_HOME="$h/cache"
 case "$shape" in
  boot) set -- --quit-after 10 ;;
  gait) set -- --fixed-fps 60 --script "$GAIT_TEST" -- render=60 runcheck ;;
  gait-bare) set -- --fixed-fps 60 --script "$GAIT_TEST" -- render=60 bare ;;
  full) set -- --fixed-fps 60 --script "$ROOM_TEST" ;;
  full-wide) set -- --fixed-fps 60 --script "$ROOM_TEST" -- wide bare ;;
  *) set -- --fixed-fps 60 --script "$TEST" -- "$shape" ;;
 esac
 if ! "$G" --headless --path "$PWD" --main-pack "$PWD/assets.sparsepck" "$@" >"$h/test.log" 2>&1; then cat "$h/test.log" >&2; exit 1;fi
 if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$h/test.log"; then cat "$h/test.log" >&2; exit 1;fi
 case "$shape" in
  boot) printf '%s\n' 'Packaged normal entry starts without script errors.' ;;
  full*) grep -Eq '^RESULT [0-9]+ passed; 0 failed' "$h/test.log"; cat "$h/test.log" ;;
  gait*) grep -Eq '^RESULT (PASS|[0-9]+ passed; 0 failed)' "$h/test.log"; cat "$h/test.log" ;;
  *) grep -Eq '^APK48 RESULT PASS' "$h/test.log"; cat "$h/test.log" ;;
 esac
)
jobs=''
for shape in $cases; do
 (run "$shape") >"$TMP/$shape.out" 2>&1 &
 jobs="$jobs $!"
done
failed=0
for id in $jobs; do wait "$id" || failed=1; done
for shape in $cases; do
 printf '\n[%s]\n' "$shape"; cat "$TMP/$shape.out"
done
exit "$failed"
