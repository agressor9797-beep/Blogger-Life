#!/bin/sh
# Build from the project root (or pass the root as argv[1]).
# Prerequisites: Godot 4.5.1 stable with its official Android release template,
# Android Build Tools 35 / Platform Tools, and a Java SDK configured in Godot.
# The same package name can update only installations sharing the signing cert.
# Supply an authorized keystore outside this checkout; never commit signing keys.
set -eu
S=$(cd "${1:-.}" && pwd)
OUT=${OUT_DIR:-"$S/build-fit41"}
G=${GODOT:-godot}
BT=${ANDROID_BUILD_TOOLS:-"${ANDROID_HOME:?Set ANDROID_HOME}/build-tools/35.0.0"}
: "${KEYSTORE:?Set KEYSTORE to a private Android keystore}" "${KEY_ALIAS:?Set KEY_ALIAS}"
: "${KS_PASS_FILE:?Set KS_PASS_FILE to a protected passfile outside the checkout}"
mkdir -p "$OUT"
case "$("$G" --version)" in 4.5.1.stable.official.*) ;; *) echo "Use Godot 4.5.1 stable"; exit 1 ;; esac
"$G" --headless --path "$S/project" --editor --import --quit
"$G" --headless --path "$S/project" --export-release AtelierOneFit41 "$OUT/Atelier-One-Fit-41-unsigned.apk"
"$BT/zipalign" -P 16 -f 4 "$OUT/Atelier-One-Fit-41-unsigned.apk" "$OUT/Atelier-One-Fit-41-aligned.apk"
set --
if [ -n "${KEY_PASS_FILE:-}" ] && [ "$KEY_PASS_FILE" != "$KS_PASS_FILE" ]; then
    set -- --key-pass "file:$KEY_PASS_FILE"
fi
"$BT/apksigner" sign "$@" --v4-signing-enabled false --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" --ks-pass file:"$KS_PASS_FILE" --out "$OUT/Atelier-One-Fit-41-Test.apk" "$OUT/Atelier-One-Fit-41-aligned.apk"
"$BT/apksigner" verify --verbose --print-certs "$OUT/Atelier-One-Fit-41-Test.apk"
"$BT/zipalign" -c -P 16 4 "$OUT/Atelier-One-Fit-41-Test.apk"
"$BT/aapt" dump badging "$OUT/Atelier-One-Fit-41-Test.apk"
sha256sum "$OUT/Atelier-One-Fit-41-Test.apk"
