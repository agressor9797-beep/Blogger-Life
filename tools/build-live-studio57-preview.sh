#!/usr/bin/env bash
# Builds one unsigned source snapshot into a side-by-side signed Android preview.
# The transient signing material is never published.
set -euo pipefail
test "$#" -eq 2
source_dir=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tools="$work/tools"
mkdir -p "$tools" "$work/snapshot" "$work/home"
export XDG_DATA_HOME="$work/home/data"
export XDG_CONFIG_HOME="$work/home/config"
export XDG_CACHE_HOME="$work/home/cache"
mkdir -p "$XDG_DATA_HOME/godot/export_templates/4.5.1.stable" "$XDG_CONFIG_HOME/godot" "$XDG_CACHE_HOME"
git -C "$source_dir" archive HEAD project tools/build-sound57.sh tools/fix-android-manifest50.py | tar -xf - -C "$work/snapshot"
python3 - "$work/snapshot" <<'PY'
from pathlib import Path
import sys
root = Path(sys.argv[1])
pkg = ('com.bloggerlife.atelier.sound57.gles', 'com.bloggerlife.atelier.sound57.livestudio')
for rel, changes in {
    'tools/build-sound57.sh': [pkg, ('Atelier-Sound-57-OpenGLES.apk', 'Atelier-57-Live-Studio-OpenGLES.apk')],
    'project/export_presets.cfg': [pkg, ('name="0.9.23-sound-test"', 'name="0.9.23-live-studio-test"'), ('name="Atelier №57 · Звуки Ателье"', 'name="Atelier №57 · Живая студия"')],
}.items():
    p = root / rel
    data = p.read_bytes()
    for old, new in changes:
        a, b = old.encode(), new.encode()
        if data.count(a) != 1 or b in data:
            raise SystemExit(f'Unexpected template content: {rel}: {old}')
        data = data.replace(a, b, 1)
    p.write_bytes(data)
PY
base=https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable
curl -fLsS --retry 2 "$base/Godot_v4.5.1-stable_linux.x86_64.zip" -o "$tools/godot.zip" &
godot_pid=$!
curl -fLsS --retry 2 "$base/Godot_v4.5.1-stable_export_templates.tpz" -o "$tools/templates.tpz" &
templates_pid=$!
export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Android SDK missing}}"
export ANDROID_BUILD_TOOLS="$ANDROID_HOME/build-tools/35.0.0"
if ! test -x "$ANDROID_BUILD_TOOLS/apksigner"; then sdkmanager 'build-tools;35.0.0'; fi
if ! test -x "$ANDROID_HOME/platform-tools/adb"; then sdkmanager platform-tools; fi
if ! test -f "$ANDROID_HOME/platforms/android-35/android.jar"; then sdkmanager 'platforms;android-35'; fi
wait "$godot_pid"
printf '%s  %s\n' '5bccbed65a94b82c7c319fdb15719ee8113a6e503976cc54e16f1c61fe95f3d74e5e40b8449b5bb89ff7f424574c20af01a4f5ef08b389e4dc338b245185b0b9' "$tools/godot.zip" | sha512sum -c -
unzip -oq "$tools/godot.zip" -d "$tools"
wait "$templates_pid"
printf '%s  %s\n' '8a65c73541184fbcf1a7afedb37c9c15ed0f3babdaafe36ff47ccc515548ac84bc7563ba5b94c253e6085b121ac608b7e03d35dfc0b2c8c690a646a8755b57e5' "$tools/templates.tpz" | sha512sum -c -
unzip -p "$tools/templates.tpz" templates/android_release.apk >"$XDG_DATA_HOME/godot/export_templates/4.5.1.stable/android_release.apk"
rm "$tools/godot.zip" "$tools/templates.tpz"
java_home=${JAVA_HOME_17_X64:-${JAVA_HOME:?Java SDK missing}}
export JAVA_HOME="$java_home"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.5.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
EOF
export GODOT="$tools/Godot_v4.5.1-stable_linux.x86_64" OUT_DIR="$out"
umask 077
export KEYSTORE="$work/livestudio57.p12" KEY_ALIAS=livestudio57 KS_PASS_FILE="$work/livestudio57.pass"
openssl rand -hex 24 >"$KS_PASS_FILE"
"$JAVA_HOME/bin/keytool" -genkeypair -alias "$KEY_ALIAS" -keyalg RSA -keysize 3072 \
  -validity 3650 -storetype PKCS12 -keystore "$KEYSTORE" -storepass:file "$KS_PASS_FILE" \
  -dname 'CN=Blogger Life Live Studio 57 Preview'
sh "$work/snapshot/tools/build-sound57.sh" "$work/snapshot"
apk="$out/Atelier-57-Live-Studio-OpenGLES.apk"
badging=$("$ANDROID_BUILD_TOOLS/aapt" dump badging "$apk")
grep -q "name='com.bloggerlife.atelier.sound57.livestudio'.*versionName='0.9.23-live-studio-test'" <<<"$badging"
grep -q "sdkVersion:'26'" <<<"$badging"
grep -q "targetSdkVersion:'35'" <<<"$badging"
if grep -q 'android.permission.INTERNET' <<<"$badging"; then echo 'Unexpected network permission' >&2; exit 1; fi
python3 - "$source_dir/project" "$apk" <<'PY'
from pathlib import Path
import subprocess, sys, zipfile
project = Path(sys.argv[1])
with zipfile.ZipFile(sys.argv[2]) as apk:
    assert apk.testzip() is None
    names = set(apk.namelist())
    for item in ('lib/arm64-v8a/libgodot_android.so', 'lib/armeabi-v7a/libgodot_android.so', 'assets/project.binary'):
        assert item in names, item
    # Verify every runtime script in the immutable checkout, not just the new ones.
    runtime = [p for p in project.rglob('*.gd') if p.relative_to(project).parts[0] not in ('tests', '.godot')]
    assert len(runtime) >= 74, len(runtime)
    for p in runtime:
        key = 'assets/'+p.relative_to(project).as_posix()
        assert apk.read(key) == p.read_bytes(), key
    changed = subprocess.check_output(['git', '-C', str(project.parent), 'diff', '--diff-filter=ACMRT', '--name-only', '-z', 'eac23e1678a6f87c6a197847315f840f2f96c125', 'HEAD', '--', 'project']).decode().split('\0')
    changed_gd = [p.removeprefix('project/') for p in changed if p.endswith('.gd') and not p.startswith('project/tests/')]
    assert any(p.startswith('career/') for p in changed_gd), changed_gd
    for p in changed_gd:
        assert apk.read('assets/'+p) == (project/p).read_bytes(), p
    for p in (project/'data/ui57').rglob('*.svg.import'):
        key = 'assets/'+p.relative_to(project).as_posix()
        info = apk.read(key).decode()
        dest = info.split('path="res://', 1)[1].split('"', 1)[0]
        assert 'assets/'+dest in names, dest
    for key in names:
        assert not key.endswith(('.p12', '.jks', '.keystore', 'export_credentials.cfg', 'atelier_life56.a', 'atelier_life56.b')), key
print('Live Studio and career gameplay sources, imported artwork, both Android ABIs and APK ZIP verified.')
PY
(cd "$out" && sha256sum Atelier-57-Live-Studio-OpenGLES.apk >SHA256SUMS.txt)
