#!/usr/bin/env bash
# Build the unsigned Godot package from the checked-out commit. No signing secrets.
set -euo pipefail
test "$#" -ge 3 && test "$#" -le 4 || { echo "usage: $0 SOURCE_ROOT PLAN OUTPUT.apk [--qa]" >&2; exit 64; }
source_dir=$(cd "$1" && pwd)
plan=$(realpath "$2")
apk=$(realpath -m "$3")
shift 3
if (( $# == 1 )) && [[ "$1" != --qa ]]; then exit 64; fi
tool_dir=$(cd "$(dirname "$0")" && pwd)
policy="$tool_dir/android_release_policy.py"
metadata=$(python3 "$policy" plan "$plan" "$@")
mapfile -t fields <<<"$metadata"
package=${fields[2]}
build_tools=${ANDROID_BUILD_TOOLS:-"${ANDROID_HOME:?}/build-tools/35.0.0"}
mkdir -p "$(dirname "$apk")"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache"
mkdir -p "$XDG_DATA_HOME/godot/export_templates/4.5.1.stable" "$XDG_CONFIG_HOME/godot" "$XDG_CACHE_HOME" "$work/snapshot"
git -C "$source_dir" archive HEAD project tools/fix-android-manifest50.py | tar -xf - -C "$work/snapshot"
project="$work/snapshot/project"
test ! -e "$project/.godot"
test ! -e "$project/export_credentials.cfg"
python3 "$policy" rewrite "$plan" --preset "$project/export_presets.cfg" "$@"

# CI always checks official Godot downloads. Tested local copies can be supplied manually.
if [[ -n ${GODOT:-} || -n ${GODOT_ANDROID_TEMPLATE:-} ]]; then
  test -x "${GODOT:?}" && test -f "${GODOT_ANDROID_TEMPLATE:?}"
else
  base=https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable
  curl -fLsS --retry 2 "$base/Godot_v4.5.1-stable_linux.x86_64.zip" -o "$work/godot.zip" &
  godot_pid=$!
  curl -fLsS --retry 2 "$base/Godot_v4.5.1-stable_export_templates.tpz" -o "$work/templates.tpz" &
  templates_pid=$!
  wait "$godot_pid"
  printf '%s  %s\n' '5bccbed65a94b82c7c319fdb15719ee8113a6e503976cc54e16f1c61fe95f3d74e5e40b8449b5bb89ff7f424574c20af01a4f5ef08b389e4dc338b245185b0b9' "$work/godot.zip" | sha512sum -c -
  unzip -oq "$work/godot.zip" -d "$work"
  GODOT="$work/Godot_v4.5.1-stable_linux.x86_64"
  wait "$templates_pid"
  printf '%s  %s\n' '8a65c73541184fbcf1a7afedb37c9c15ed0f3babdaafe36ff47ccc515548ac84bc7563ba5b94c253e6085b121ac608b7e03d35dfc0b2c8c690a646a8755b57e5' "$work/templates.tpz" | sha512sum -c -
  GODOT_ANDROID_TEMPLATE="$work/android_release.apk"
  unzip -p "$work/templates.tpz" templates/android_release.apk >"$GODOT_ANDROID_TEMPLATE"
  rm -- "$work/templates.tpz" "$work/godot.zip"
fi
case "$("$GODOT" --version)" in 4.5.1.stable.official.*) ;; *) echo 'Use official Godot 4.5.1' >&2; exit 1 ;; esac
cp "$GODOT_ANDROID_TEMPLATE" "$XDG_DATA_HOME/godot/export_templates/4.5.1.stable/android_release.apk"
cat >"$XDG_CONFIG_HOME/godot/editor_settings-4.5.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "${ANDROID_HOME:?}"
export/android/java_sdk_path = "${JAVA_HOME:?}"
EOF
run_godot() {
  local log=$1; shift
  if ! "$GODOT" "$@" >"$log" 2>&1 || grep -Eq '^SCRIPT ERROR:|^ERROR:' "$log"; then
    cat "$log" >&2
    return 1
  fi
}
run_godot "$work/import.log" --headless --path "$project" --editor --import --quit
run_godot "$work/export.log" --headless --path "$project" --export-release "AtelierSound57OpenGLES" "$work/raw.apk"
python3 - "$work/snapshot/tools/fix-android-manifest50.py" "$work/raw.apk" "$work/normalized.apk" "$package" <<'PY'
import importlib.util
import sys
import zipfile
spec = importlib.util.spec_from_file_location('manifest_fix', sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
with zipfile.ZipFile(sys.argv[2]) as old, zipfile.ZipFile(sys.argv[3], 'w', allowZip64=False) as fresh:
    for info in old.infolist():
        data = old.read(info)
        if info.filename == 'AndroidManifest.xml':
            data = module.patch_manifest(data, sys.argv[4], 'gles', 26)
        fresh.writestr(info, data, compresslevel=5)
PY
"$build_tools/zipalign" -P 16 -f 4 "$work/normalized.apk" "$work/aligned.apk"
"$build_tools/zipalign" -P 16 -c 4 "$work/aligned.apk"
python3 "$policy" verify "$plan" --aapt "$build_tools/aapt" --apk "$work/aligned.apk" --source "$project" "$@"
mv -- "$work/aligned.apk" "$apk"
