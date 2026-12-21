#!/usr/bin/env bash
# Build the approved game in an isolated snapshot. No publishing or device install.
set -euo pipefail
umask 077
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
BASE=$(realpath "${1:?Usage: build-street65.sh SOURCE_ROOT OUT_DIR [android|desktop|all]}")
OUT=$(realpath -m "${2:?Output directory}")
MODE=${3:-all}
case "$MODE" in android|desktop|all) ;; *) exit 64 ;; esac
G=${GODOT:-godot}
J=${JAVA_HOME:?JDK 17 required}
SDK=${ANDROID_SDK_ROOT:-${ANDROID_HOME:?Android SDK is required}}
BT="$SDK/build-tools/35.0.0"
# Never use a workspace checkout or .git as output; only write to explicit output and disposable work.
[[ -f "$BASE/project/project.godot" && -f "$BASE/tools/fix-android-manifest50.py" ]]
if [[ -n ${EXPECT_SOURCE_COMMIT:-} ]]; then
 [[ "$(git -C "$BASE" rev-parse HEAD)" == "$EXPECT_SOURCE_COMMIT" ]]
 [[ -z "$(git -C "$BASE" status --porcelain --untracked-files=normal)" ]]
fi
if [[ ${ANDROID_PREFLIGHT_ONLY:-0} != 1 ]]; then
 art="$BASE/project/data/atelier57/street-v65.glb"
 [[ -s "$art" ]]
 [[ "$(sha256sum "$art" | cut -d' ' -f1)" == 2e484defc05d814661120b0240a4c1ff120d86171d5bc75ef53666480a3aada7 ]]
fi
[[ "$OUT" != "$BASE" && "$OUT" != "$BASE/project"* && "$OUT" != "$BASE/.git"* ]]
mkdir -p "$OUT/verification"
if [[ -n ${EXPECT_SOURCE_COMMIT:-} ]]; then printf '%s\n' "$EXPECT_SOURCE_COMMIT" >"$OUT/verification/source-commit.txt"; fi
WORK=$(mktemp -d "${BUILD_SCRATCH:-${RUNNER_TEMP:-/tmp}}/street65-export.XXXXXXXX")
trap 'rm -rf -- "$WORK"' EXIT
[[ "$("$G" --version)" == 4.5.1.stable.official.* ]]
export JAVA_HOME="$J" PATH="$J/bin:$PATH" ANDROID_HOME="$SDK" ANDROID_SDK_ROOT="$SDK"
export XDG_CONFIG_HOME="$WORK/config" XDG_CACHE_HOME="$WORK/cache"
export XDG_DATA_HOME=${GODOT_TEMPLATE_XDG_DATA:-${XDG_DATA_HOME:-"$HOME/.local/share"}}
mkdir -p "$WORK/project" "$WORK/config/godot" "$WORK/cache"
cat >"$WORK/config/godot/editor_settings-4.5.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$SDK"
export/android/java_sdk_path = "$J"
EOF
tar --exclude=.godot --exclude='*.tmp' --exclude=export_credentials.cfg -C "$BASE/project" -cf - . | tar -C "$WORK/project" -xf -
cat >"$WORK/project/export_presets.cfg" <<'EOF'
[preset.0]
name="Street65 Android Release"
platform="Android"
runnable=true
export_filter="all_resources"
include_filter="*.txt,*.json"
exclude_filter="tests/*"
export_path=""
script_export_mode=0

[preset.0.options]
gradle_build/use_gradle_build=false
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=92365
version/name="0.9.23-streetsignal65"
package/unique_name="com.bloggerlife.atelier.streetsignal65"
package/name="Atelier 57 · Стрит-сигнал"
package/signed=false
screen/immersive_mode=true
permissions/internet=false

[preset.1]
name="Street65 Linux Portable"
platform="Linux"
runnable=true
export_filter="all_resources"
include_filter="*.txt,*.json"
exclude_filter="tests/*"
export_path=""
script_export_mode=0

[preset.1.options]
binary_format/architecture="x86_64"
binary_format/embed_pck=false
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false

[preset.2]
name="Street65 Windows Portable"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="*.txt,*.json"
exclude_filter="tests/*"
export_path=""
script_export_mode=0

[preset.2.options]
binary_format/architecture="x86_64"
binary_format/embed_pck=false
debug/export_console_wrapper=0
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
EOF
cd "$WORK/project"
checked(){ local log=$1;shift; if ! "$G" "$@" >"$OUT/verification/$log" 2>&1; then tail -n 40 "$OUT/verification/$log"; return 1;fi; if grep -Eq '^SCRIPT ERROR:|^ERROR:' "$OUT/verification/$log"; then grep -En '^SCRIPT ERROR:|^ERROR:' "$OUT/verification/$log" | head -40;return 1;fi; }
checked import.log --headless --path "$WORK/project" --editor --import --quit
if [[ "$MODE" == android || "$MODE" == all ]]; then
 [[ -x "$BT/apksigner" && -x "$BT/zipalign" && -x "$BT/aapt" ]]
 checked android-export.log --headless --path "$WORK/project" --export-release "Street65 Android Release" "$WORK/unsigned.apk"
 python3 "$script_dir/normalize-unsigned.py" "$BASE/tools/fix-android-manifest50.py" "$WORK/unsigned.apk" "$WORK/normalized.apk" >"$OUT/verification/unsigned-manifest.json"
 "$BT/zipalign" -P 16 -f 4 "$WORK/normalized.apk" "$WORK/aligned.apk"
 # Optional private files permit same-package updates. Fallback makes a one-off test signer for this build only.
 if [[ -n ${ANDROID_KEYSTORE:-} ]]; then
  KS=$ANDROID_KEYSTORE; PASS=${ANDROID_KEYSTORE_PASS_FILE:?}; ALIAS=${ANDROID_KEY_ALIAS:-street65}
 else
  KS="$WORK/street65.test.p12"; PASS="$WORK/keystore.pass"; ALIAS=street65
  python3 -c 'import secrets; print(secrets.token_urlsafe(34))' >"$PASS"
  "$J/bin/keytool" -genkeypair -storetype PKCS12 -keystore "$KS" -storepass:file "$PASS" -alias "$ALIAS" -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=Atelier 57 Street Signal, OU=Isolated Test Release" >"$WORK/signer.log" 2>&1
 fi
 "$BT/apksigner" sign --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled true --v4-signing-enabled false --ks "$KS" --ks-key-alias "$ALIAS" --ks-pass "file:$PASS" --out "$WORK/signed.apk" "$WORK/aligned.apk"
 APK="$OUT/Atelier-57-Street-Signal-V6.5-Android.apk"
 [[ ! -e "$APK" ]]
 expect=()
 [[ ${ANDROID_PREFLIGHT_ONLY:-0} == 1 ]] || expect=(--expect-outfit)
 python3 "$script_dir/verify-android-artifact.py" "$WORK/signed.apk" "$BT" "${expect[@]}" >"$OUT/verification/android.json"
 mv "$WORK/signed.apk" "$APK"
 chmod 644 "$APK"
 sha256sum "$APK"
fi
if [[ "$MODE" == desktop || "$MODE" == all ]]; then
 for platform in Linux Windows; do
  D="$WORK/$platform";mkdir -p "$D"
  exe=Atelier-57-Street-Signal
  [[ "$platform" != Windows ]] || exe="$exe.exe"
  checked "export-$platform.log" --headless --path "$WORK/project" --export-release "Street65 $platform Portable" "$D/$exe"
  [[ -s "$D/$exe" && -s "$D/Atelier-57-Street-Signal.pck" ]]
  case "$platform" in
  Linux) file "$D/$exe" | grep -Eq 'ELF 64-bit.*x86-64';chmod 755 "$D/$exe";;
  Windows) file "$D/$exe" | grep -Eq 'PE32\+.*x86-64';;
  esac
  case "$platform" in Linux) first="./$exe";; Windows) first="$exe";; esac
  printf '%s\n\n%s\n%s\n' 'Atelier 57 · Стрит-сигнал V6.5' "Keep $exe alongside its .pck data file." "Start $first." >"$D/README.txt"
  dest="$OUT/Atelier-57-Street-Signal-V6.5-$platform-x86_64.zip"
  [[ ! -e "$dest" ]]
  (cd "$D"; zip -q -6 "$WORK/$platform-portable.zip" "$exe" Atelier-57-Street-Signal.pck README.txt)
  unzip -tq "$WORK/$platform-portable.zip"
  mv "$WORK/$platform-portable.zip" "$dest"
  chmod 644 "$dest"
  sha256sum "$dest"
 done
fi
