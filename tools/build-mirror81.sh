#!/bin/sh
# Build the standalone OpenGL ES Mirror + HipFit 81 test package; no deployment.
set -eu
[ "$#" -eq 1 ] || { echo "Usage: $0 SOURCE_ROOT" >&2; exit 64; }
BASE=$(cd "$1" && pwd)
G=${GODOT:-godot}
BT=${ANDROID_BUILD_TOOLS:-"${ANDROID_HOME:?}/build-tools/35.0.0"}
: "${KEYSTORE:?}" "${KEY_ALIAS:?}" "${KS_PASS_FILE:?}"
mkdir -p "${OUT_DIR:-$BASE/build-mirror81}"; OUT=$(cd "${OUT_DIR:-$BASE/build-mirror81}" && pwd)
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo 'Use official Godot 4.5.1' >&2; exit 1 ;; esac
umask 077
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
checked() {
 log=$1; shift
 if ! "$G" "$@" >"$log" 2>&1; then cat "$log"; return 1; fi
 cat "$log"
 if grep -Eq '^SCRIPT ERROR:|^ERROR:' "$log"; then echo 'Godot reported errors; rejecting APK.' >&2; return 1; fi
}
checked "$TMP/import.log" --headless --path "$BASE/project" --editor --import --quit
checked "$TMP/export.log" --headless --path "$BASE/project" --export-release "AtelierMirror81" "$TMP/unsigned.apk"
python3 "$BASE/tools/mirror81/normalize_package.py" "$TMP/unsigned.apk" "$TMP/normalized.apk"
truncate -s 0 "$TMP/unsigned.apk"
"$BT/zipalign" -P 16 -f 4 "$TMP/normalized.apk" "$TMP/aligned.apk"
truncate -s 0 "$TMP/normalized.apk"
set --
if [ -n "${KEY_PASS_FILE:-}" ] && [ "$KEY_PASS_FILE" != "$KS_PASS_FILE" ]; then set -- --key-pass "file:$KEY_PASS_FILE"; fi
APK="$OUT/Atelier-Mirror-81.apk"
"$BT/apksigner" sign "$@" --min-sdk-version 24 --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true --v4-signing-enabled false --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" --ks-pass "file:$KS_PASS_FILE" --out "$TMP/signed.apk" "$TMP/aligned.apk"
"$BT/apksigner" verify --min-sdk-version 23 --verbose "$TMP/signed.apk"
"$BT/zipalign" -P 16 -c 4 "$TMP/signed.apk"
"$BT/aapt2" dump badging "$TMP/signed.apk" > "$TMP/badging.txt"
grep -F "package: name='com.bloggerlife.atelier.mirror81.test' versionCode='81' versionName='0.9.42-mirror81'" "$TMP/badging.txt"
grep -E "^(minSdkVersion|sdkVersion):'26'" "$TMP/badging.txt"
grep -F "targetSdkVersion:'35'" "$TMP/badging.txt"
grep -F "launchable-activity:" "$TMP/badging.txt"
if grep -Fq android.permission.INTERNET "$TMP/badging.txt"; then echo 'Unexpected network permission' >&2; exit 1; fi
mv "$TMP/signed.apk" "$APK"
sha256sum "$APK"
python3 "$BASE/tools/verify_sparse.py" "$APK"
