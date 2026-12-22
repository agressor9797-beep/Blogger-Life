#!/bin/sh
# Build the isolated OpenGL ES 63 test package; no deployment.
set -eu
[ "$#" -eq 1 ] || { echo "Usage: $0 SOURCE_ROOT" >&2; exit 64; }
BASE=$(cd "$1" && pwd)
G=${GODOT:-godot}
BT=${ANDROID_BUILD_TOOLS:-"${ANDROID_HOME:?}/build-tools/35.0.0"}
: "${KEYSTORE:?}" "${KEY_ALIAS:?}" "${KS_PASS_FILE:?}"
mkdir -p "${OUT_DIR:-$BASE/build-quality63}"; OUT=$(cd "${OUT_DIR:-$BASE/build-quality63}" && pwd)
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo 'Use official Godot 4.5.1' >&2; exit 1 ;; esac
umask 077
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/project"
tar --exclude=.godot --exclude=.git --exclude='*.tmp' --exclude=export_credentials.cfg -C "$BASE/project" -cf - . | tar -C "$TMP/project" -xf -
checked() {
 log=$1; shift
 if ! "$G" "$@" >"$log" 2>&1; then cat "$log"; return 1; fi
 cat "$log"
 if grep -Eq '^SCRIPT ERROR:|^ERROR:' "$log"; then echo 'Godot reported errors; rejecting APK.' >&2; return 1; fi
}
checked "$TMP/import.log" --headless --path "$TMP/project" --editor --import --quit
checked "$TMP/export.log" --headless --path "$TMP/project" --export-release "AtelierQuality63Standalone" "$TMP/unsigned.apk"
python3 - "$BASE/tools/fix-android-manifest50.py" "$TMP/unsigned.apk" "$TMP/normalized.apk" <<'PY'
import importlib.util, sys, zipfile
from pathlib import Path
modspec = importlib.util.spec_from_file_location('manifest_fix', sys.argv[1])
mod=importlib.util.module_from_spec(modspec)
modspec.loader.exec_module(mod)
with zipfile.ZipFile(sys.argv[2]) as old, zipfile.ZipFile(sys.argv[3], 'w', allowZip64=False) as fresh:
    for info in old.infolist():
        data=old.read(info)
        if info.filename=='AndroidManifest.xml':
            data=mod.patch_manifest(data, 'com.bloggerlife.atelier.sereinfix63.test', 'gles', 26)
        fresh.writestr(info, data, compresslevel=5)
PY
"$BT/zipalign" -P 16 -f 4 "$TMP/normalized.apk" "$TMP/aligned.apk"
set --
if [ -n "${KEY_PASS_FILE:-}" ] && [ "$KEY_PASS_FILE" != "$KS_PASS_FILE" ]; then set -- --key-pass "file:$KEY_PASS_FILE"; fi
APK="$OUT/Serein63.apk"
"$BT/apksigner" sign "$@" --v4-signing-enabled false --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" --ks-pass "file:$KS_PASS_FILE" --out "$TMP/signed.apk" "$TMP/aligned.apk"
"$BT/apksigner" verify --verbose "$TMP/signed.apk"
"$BT/zipalign" -P 16 -c 4 "$TMP/signed.apk"
mv "$TMP/signed.apk" "$APK"
sha256sum "$APK"
python3 "$BASE/tools/verify_sparse.py" "$APK"
