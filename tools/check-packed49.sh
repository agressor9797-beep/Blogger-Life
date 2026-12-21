#!/bin/sh
# Validate exported Android artifact locally; doesn't start an Android device.
set -eu
[ "$#" -eq 1 ] || { printf '%s\n' 'Usage: check-packed49.sh build.apk' >&2; exit 64; }
BASE=$(cd "$(dirname "$0")/.." && pwd)
SRC=$(realpath "${APK49_SOURCE:-$BASE/project}")
A=$(realpath "$1"); G=$(command -v "${GODOT:-godot}")
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo 'Use official Godot 4.5.1' >&2; exit 1 ;; esac
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
python3 - "$A" "$SRC" <<'PY'
from pathlib import Path, PurePosixPath
import zipfile, sys, hashlib, re
apk, source=map(Path,sys.argv[1:]); bundle=Path('pack')
with zipfile.ZipFile(apk) as z:
    if bad:=z.testzip(): raise ValueError(f'Bad ZIP CRC: {bad}')
    names=set(z.namelist()); matched=set()
    if len(names)!=len(z.infolist()): raise ValueError('Duplicate ZIP entry')
    actual_abis={n.split('/')[1] for n in names if n.startswith('lib/') and n.endswith('/libgodot_android.so')}
    if actual_abis!={'arm64-v8a','armeabi-v7a'} or 'assets/apartment.gd' in names: raise ValueError('Invalid Android ABI or obsolete top-down controller')
    if forbidden:=[n for n in names if re.search(r'data/mocap48/run[a-z_0-9]+\.json|archive-running48|motion_sources|\.bvh$|\.blend$|\.apk$|\.p12$|\.jks$|\.keystore$|/.android/|/.ssh/|/sign-pass$',n,re.IGNORECASE)]:
        raise ValueError(f'Running/authoring/private assets erroneously shipped: {forbidden}')
    app=(z.read('AndroidManifest.xml'))
    def contains(v):return v.encode() in app or v.encode('utf-16le') in app
    assert contains('com.bloggerlife.atelier.optimization49') and not contains('android.permission.INTERNET')
    for key in ('one.glb','atelier_room/apartment46.glb'):
        remap='assets/data/'+key+'.import'
        if remap not in names: raise ValueError(f'No import remap for {key}')
        imported=re.search(rb'^path="res://([^\"]+)"',z.read(remap),re.MULTILINE)
        if not imported or 'assets/'+imported.group(1).decode() not in names: raise ValueError(f'No imported resource for {key}')
        print(f'Verified model {key}:',imported.group(1).decode())
    for i in z.infolist():
        p=PurePosixPath(i.filename)
        if p.is_absolute() or '..' in p.parts or '\\' in i.filename: raise ValueError(f'Unexpected path: {p}')
        if i.is_dir() or p.parts[:1]!=('assets',): continue
        rel=p.relative_to('assets'); target=bundle/rel; b=z.read(i)
        target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(b)
        if rel.suffix in ('.gd','.gdshader','.gdshaderinc','.json'):
            if (source/rel).read_bytes()!=b:raise ValueError(f'APK differs from frozen source: {rel}')
            matched.add(str(rel))
    required={'thirdperson.gd','thirdperson_room.gd','thirdperson_hud.gd','thirdperson_walk.gd','stage.gd','editor.gd','locomotion48.gd','mocap_pose48.gd','sole_clearance48.gd','sole_profiles.gd'}
    needed_bank={'data/mocap48/'+p.name for p in (source/'data/mocap48').glob('*.json')}
    if len(needed_bank)!=14:raise ValueError(f'Expected 14 non-running runtime clips, found {len(needed_bank)}')
    if d:=(required|needed_bank)-matched:raise ValueError(f'Absent: {d}')
    for f in ('project.binary','assets.sparsepck','locomotion48.gd','mocap_pose48.gd','thirdperson.gd','data/mocap48/walk02.json','thirdperson_room.gd','editor.gd'):
        print(f'{f} SHA256:',hashlib.sha256((bundle/f).read_bytes()).hexdigest())
    credits=z.read('assets/NOTICE.txt').decode()
    if 'ACCAD' not in credits or 'CC BY 3.0' not in credits:raise ValueError('No applicable motion-capture attribution')
    print(f'{len(matched)} source scripts, shaders and JSON files match the APK, including all 14 non-running clips.')
    print('No legacy top-down, running animations, source meshes, BVH or signing keys shipped; ACCAD credit retained.')
PY
cd pack
export ATELIER_TEST=1
unset ATELIER46_PRESERVE_FIXTURE GAIT48_TRACE
cases='boot default wide'
if [ -n "${APK49_ROOM_TEST:-}" ]; then
 test -f "$APK49_ROOM_TEST"
 cases="$cases room room-wide"
fi
if [ -n "${APK49_UI_TEST:-}" ]; then
 test -f "$APK49_UI_TEST"
 cases="$cases ui ui-wide"
fi
run() (
 shape="$1"; h="$TMP/$shape"; mkdir -p "$h/data" "$h/conf" "$h/cache"
 export HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/conf" XDG_CACHE_HOME="$h/cache"
 # Optional full acceptance test passed by QA; archive independent smoke is always run.
 case "$shape" in
  boot) set -- --quit-after 10 ;;
  room) set -- --fixed-fps 60 --script "$APK49_ROOM_TEST" -- shoes ;;
  room-wide) set -- --fixed-fps 60 --script "$APK49_ROOM_TEST" -- shoes wide ;;
  room-input) set -- --fixed-fps 60 --script "$APK49_ROOM_TEST" -- camera-input ;;
  ui) set -- --fixed-fps 60 --script "$APK49_UI_TEST" ;;
  ui-wide) set -- --fixed-fps 60 --script "$APK49_UI_TEST" -- wide ;;
  *) set -- --fixed-fps 60 --script "$BASE/tests/apk-apartment49.gd" -- "$shape" ;;
 esac
 if ! "$G" --headless --path "$PWD" --main-pack "$PWD/assets.sparsepck" "$@" >"$h/test.log" 2>&1; then cat "$h/test.log" >&2; exit 1;fi
 if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$h/test.log"; then cat "$h/test.log" >&2; exit 1;fi
 case "$shape" in
  boot) printf '%s\n' 'Packaged normal entry starts without script errors.' ;;
  room*) cat "$h/test.log"; grep -Eq '^RESULT [0-9]+ passed; 0 failed' "$h/test.log" ;;
  ui*) cat "$h/test.log"; grep -F '"failed":[]' "$h/test.log" | grep -q '^UI49 ' ;;
  *) cat "$h/test.log"; grep -Eq '^APK49 RESULT PASS' "$h/test.log" ;;
 esac
)
jobs=''
for shape in $cases; do (run "$shape") >"$TMP/$shape.out" 2>&1 & jobs="$jobs $!"; done
failed=0
for id in $jobs; do wait "$id" || failed=1; done
for shape in $cases; do printf '\n[%s]\n' "$shape"; cat "$TMP/$shape.out"; done
exit "$failed"
