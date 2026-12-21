#!/bin/sh
# Offline standalone Android test build #44. Invoke with an optional checkout root.
# Prerequisites: Godot 4.5.1 official editor + Android templates, Linux Java (17+),
# SDK Platform/Build Tools 35 and platform-tools. Set Android SDK/Java in Godot.
# All signing data belongs outside the source tree. No existing buyer save is opened.
set -eu
S=$(cd "${1:-.}" && pwd)
G=${GODOT:-godot}
BT=${ANDROID_BUILD_TOOLS:-"${ANDROID_HOME:?Set ANDROID_HOME}/build-tools/35.0.0"}
: "${KEYSTORE:?Set KEYSTORE to a private Android keystore}" "${KEY_ALIAS:?Set KEY_ALIAS}"
: "${KS_PASS_FILE:?Set KS_PASS_FILE to a protected passfile outside the checkout}"
mkdir -p "${OUT_DIR:-$S/build-thirdperson44}"
OUT=$(cd "${OUT_DIR:-$S/build-thirdperson44}" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo "Use official Godot 4.5.1" >&2; exit 1 ;; esac
# Godot may return success on a broken GDScript dependency. Check its diagnostics too.
godot_checked() {
 log=$1; shift
 if ! "$G" "$@" >"$log" 2>&1; then cat "$log" >&2; return 1; fi
 cat "$log"
 if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then
  echo "Godot reported errors; rejecting this build." >&2; return 1
 fi
}
godot_checked "$TMP/import.log" --headless --path "$S/project" --editor --import --quit
godot_checked "$TMP/export.log" --headless --path "$S/project" --export-release AtelierOneThirdPersonTest "$TMP/unsigned.apk"
"$BT/zipalign" -P 16 -f 4 "$TMP/unsigned.apk" "$TMP/aligned.apk"
set --
if [ -n "${KEY_PASS_FILE:-}" ] && [ "$KEY_PASS_FILE" != "$KS_PASS_FILE" ]; then
 set -- --key-pass "file:$KEY_PASS_FILE"
fi
APK="$OUT/Atelier-One-ThirdPerson-44.apk"
"$BT/apksigner" sign "$@" --v4-signing-enabled false --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" --ks-pass "file:$KS_PASS_FILE" --out "$APK" "$TMP/aligned.apk"
"$BT/apksigner" verify --verbose --print-certs "$APK"
"$BT/zipalign" -c -P 16 4 "$APK"
"$BT/aapt" dump badging "$APK"
sha256sum "$APK"
