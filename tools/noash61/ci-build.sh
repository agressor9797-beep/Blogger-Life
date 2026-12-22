#!/usr/bin/env bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REPOSITORY:-} == agressor9797-beep/Blogger-Life && ${GITHUB_REF:-} == refs/heads/publish/no-ash61 ]]
base=66e164f595548f2fdc9a43824cd0a60399d15120
test "$(git rev-parse HEAD^)" = "$base"
tmp="$(mktemp -d "${RUNNER_TEMP:?}/noash61-ci.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/profile"/{data,config,cache} "$tmp/output"
export XDG_DATA_HOME="$tmp/profile/data" XDG_CONFIG_HOME="$tmp/profile/config" XDG_CACHE_HOME="$tmp/profile/cache"
export GODOT_SILENCE_ROOT_WARNING=1
downloads='https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable'
curl -fLS --retry 4 --connect-timeout 15 --max-time 1200 "$downloads/Godot_v4.5.1-stable_linux.x86_64.zip" -o "$tmp/godot.zip"
printf '%s  %s\n' 5bccbed65a94b82c7c319fdb15719ee8113a6e503976cc54e16f1c61fe95f3d74e5e40b8449b5bb89ff7f424574c20af01a4f5ef08b389e4dc338b245185b0b9 "$tmp/godot.zip" | sha512sum -c
unzip -p "$tmp/godot.zip" >"$tmp/bin/godot"
chmod 0755 "$tmp/bin/godot"
export GODOT="$tmp/bin/godot"
curl -fLS --retry 4 --connect-timeout 15 --max-time 1500 "$downloads/Godot_v4.5.1-stable_export_templates.tpz" -o "$tmp/templates.tpz"
printf '%s  %s\n' 8a65c73541184fbcf1a7afedb37c9c15ed0f3babdaafe36ff47ccc515548ac84bc7563ba5b94c253e6085b121ac608b7e03d35dfc0b2c8c690a646a8755b57e5 "$tmp/templates.tpz" | sha512sum -c
templates="$XDG_DATA_HOME/godot/export_templates/4.5.1.stable"
mkdir -p "$templates"
for n in android_release.apk linux_release.x86_64 windows_release_x86_64.exe; do unzip -p "$tmp/templates.tpz" "templates/$n" >"$templates/$n"; test -s "$templates/$n"; done
export JAVA_HOME="${JAVA_HOME_17_X64:-${JAVA_HOME:-}}"
export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
test -x "$JAVA_HOME/bin/java"
test -d "$ANDROID_HOME"
export ANDROID_BUILD_TOOLS="$ANDROID_HOME/build-tools/35.0.0"
if [[ ! -x "$ANDROID_BUILD_TOOLS/apksigner" || ! -x "$ANDROID_HOME/platform-tools/adb" ]]; then
  sdkmanager "platform-tools" "build-tools;35.0.0"
fi
mkdir -p "$XDG_CONFIG_HOME/godot"
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" "$JAVA_HOME" >"$XDG_CONFIG_HOME/godot/editor_settings-4.5.tres"

export GODOT_TEMPLATE_XDG_DATA="$XDG_DATA_HOME"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export EXPECT_SOURCE_COMMIT="$(git rev-parse HEAD)"
bash tools/noash61/build-noash61.sh "$PWD" "$RUNNER_TEMP/noash61-release" all
