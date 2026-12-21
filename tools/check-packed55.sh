#!/bin/sh
# Validate archive contents and normal game/UI entry from the actual APK.
set -eu
[ "$#" -eq 2 ] || { echo 'Usage: check-packed55.sh <apk> gles' >&2; exit 64; }
BASE=$(cd "$(dirname "$0")/.." && pwd)
SRC=$(realpath "${APK55_SOURCE:-$BASE/project}")
A=$(realpath "$1"); G=$(command -v "${GODOT:-godot}")
VARIANT="$2"; case "$VARIANT" in gles) ;; *) exit 64 ;; esac
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo 'Use official Godot 4.5.1' >&2; exit 1 ;; esac
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
DEST=${APK55_EXTRACT:-$TMP/pack}; mkdir "$DEST"; DEST=$(realpath "$DEST")
python3 - "$A" "$SRC" "$DEST" "$VARIANT" <<'PY'
from pathlib import Path, PurePosixPath
import zipfile, sys, hashlib, re
apk, source, bundle=map(Path,sys.argv[1:4]); variant=sys.argv[4]
with zipfile.ZipFile(apk) as z:
    if f:=z.testzip(): raise ValueError(f'Bad ZIP CRC: {f}')
    names=set(z.namelist()); matched=set()
    if len(names)!=len(z.infolist()): raise ValueError('Duplicate ZIP entry')
    actual_abis={n.split('/')[1] for n in names if n.startswith('lib/') and n.endswith('/libgodot_android.so')}
    if actual_abis!={'arm64-v8a','armeabi-v7a'} or 'assets/apartment.gd' in names: raise ValueError('Unexpected Android ABI or obsolete top-down controller')
    if forbidden:=[n for n in names if re.search(r'data/mocap48/run[a-z_0-9]+\.json|archive-running48|motion_sources|\.bvh$|\.blend$|\.apk$|\.p12$|\.jks$|\.keystore$|/.android/|/.ssh/|/sign-pass$',n,re.IGNORECASE)]:
        raise ValueError(f'Running/authoring/private assets erroneously shipped: {forbidden}')
    app=z.read('AndroidManifest.xml')
    def contains(v):return v.encode() in app or v.encode('utf-16le') in app
    assert contains('com.bloggerlife.atelier.sunset55.'+variant) and contains('com.bloggerlife.atelier.sunset55.'+variant+'.fileprovider')
    assert not any(contains('android.permission.'+p) for p in ('INTERNET','READ_EXTERNAL_STORAGE','WRITE_EXTERNAL_STORAGE','MANAGE_EXTERNAL_STORAGE'))
    for key in ('one.glb','atelier_room/apartment46.glb','sunset55/kitchen55.glb'):
        remap='assets/data/'+key+'.import'
        if remap not in names: raise ValueError(f'No import remap for {key}')
        imported=re.search(rb'^path="res://([^"]+)"',z.read(remap),re.MULTILINE)
        if not imported or 'assets/'+imported.group(1).decode() not in names: raise ValueError(f'Missing model {key}')
        print(f'Verified model {key}:',imported.group(1).decode())
    for i in z.infolist():
        p=PurePosixPath(i.filename)
        if p.is_absolute() or '..' in p.parts or '\\' in i.filename: raise ValueError(f'Unexpected path: {p}')
        if i.is_dir() or p.parts[:1]!=('assets',): continue
        rel=p.relative_to('assets'); target=bundle/rel
        target.parent.mkdir(parents=True,exist_ok=True);b=z.read(i);target.write_bytes(b)
        if rel.suffix in ('.gd','.gdshader','.gdshaderinc','.json'):
            if not (source/rel).is_file() or (source/rel).read_bytes()!=b:raise ValueError(f'APK differs from frozen source: {rel}')
            matched.add(str(rel))
    needed={'diagnostics50.gd','diagnostics50_android.gd','diagnostics50_panel.gd','diagnostic_modes50.gd','thirdperson.gd','steering53.gd','touch_panel53.gd','touch_profile53.gd','editor.gd','stage.gd','room_joinery51.gdshader','room_opaque51.gdshader','room_plaster51.gdshader'}
    if missing:=needed-matched:raise ValueError(f'Missing scripts: {missing}')
    print(len(matched),'source resources compared byte for byte to the signed APK.')
    print('No network/storage permissions; FileProvider has the variant-specific authority.')
    for f in ('project.binary','assets.sparsepck',*sorted(needed)):
        print(f,hashlib.sha256((bundle/f).read_bytes()).hexdigest())
PY
export APK55_EXPECT_VARIANT="$VARIANT" ATELIER_TEST=1
mkdir -p "$TMP/h" "$TMP/data" "$TMP/config" "$TMP/cache"
export HOME="$TMP/h" XDG_DATA_HOME="$TMP/data" XDG_CONFIG_HOME="$TMP/config" XDG_CACHE_HOME="$TMP/cache"
for stage in boot ui; do
 if [ "$stage" = boot ]; then set -- --quit-after 10;
 else set -- --fixed-fps 60 --script "$BASE/tests/apk-sunset55.gd"; fi
 if ! "$G" --headless --path "$DEST" --main-pack "$DEST/assets.sparsepck" "$@" >"$TMP/$stage.log" 2>&1; then cat "$TMP/$stage.log"; exit 1;fi
 if grep -Eq '^SCRIPT ERROR:|^ERROR:' "$TMP/$stage.log"; then cat "$TMP/$stage.log"; exit 1;fi
 cat "$TMP/$stage.log"
 if [ "$stage" = boot ];then echo 'APK55 normal startup passed'; fi
done
