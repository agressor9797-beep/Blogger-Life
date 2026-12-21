#!/usr/bin/env bash
# Builds one unsigned source snapshot into a side-by-side signed Android preview.
# The transient signing material is never published.
set -euo pipefail
test "$#" -eq 2
source_dir=$(cd "$1" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
work=$(mktemp -d)
apk_name=Atelier-57-Chat-Moderation-OpenGLES.apk
test ! -e "$out/$apk_name"
test ! -e "$out/SHA256SUMS.txt"
git -C "$source_dir" merge-base --is-ancestor c78e8e9b979afef3a7279dab6d220135c99970b7 HEAD
trap 'rm -rf "$work"' EXIT
tools="$work/tools"
mkdir -p "$tools" "$work/snapshot" "$work/home"
export XDG_DATA_HOME="$work/home/data"
export XDG_CONFIG_HOME="$work/home/config"
export XDG_CACHE_HOME="$work/home/cache"
mkdir -p "$XDG_DATA_HOME/godot/export_templates/4.5.1.stable" "$XDG_CONFIG_HOME/godot" "$XDG_CACHE_HOME"
# Retain the social/world/streaming/donation regressions and add the moderation gate.
# Test scripts and documentation are in the source tag, not the Android project.
moderation_test=tests/57/moderation_model.gd
moderation_docs=LIVE-MODERATION57-RU.md
donations_test=tests/57/donations_model.gd
donations_docs=STREAM-DONATIONS57-RU.md
broadcast_test=tests/57/streaming_chat.gd
broadcast_docs=LIVE-BROADCAST57-RU.md
social_test=tests/57/social_platforms.gd
social_world=tests/57/social_world.gd
social_docs=SOCIAL-PLATFORMS57-RU.md
feature_changes=$(git -C "$source_dir" diff --diff-filter=AM --name-only c78e8e9b979afef3a7279dab6d220135c99970b7 HEAD -- "$moderation_test" "$moderation_docs")
for source in "$moderation_test" "$moderation_docs" "$donations_test" "$donations_docs" "$broadcast_test" "$broadcast_docs" "$social_test" "$social_world" "$social_docs"; do
  git -C "$source_dir" cat-file -e "HEAD:$source"
done
for source in "$moderation_test" "$moderation_docs"; do
  grep -Fxq "$source" <<<"$feature_changes" || {
    echo "Missing new moderation source material: $source" >&2
    exit 1
  }
done
git -C "$source_dir" archive HEAD project "$moderation_test" "$moderation_docs" "$donations_test" "$donations_docs" "$broadcast_test" "$broadcast_docs" "$social_test" "$social_world" "$social_docs" tools/build-sound57.sh tools/fix-android-manifest50.py | tar -xf - -C "$work/snapshot"
python3 - "$work/snapshot" <<'PY'
from pathlib import Path
import sys
root = Path(sys.argv[1])
pkg = ('com.bloggerlife.atelier.sound57.gles', 'com.bloggerlife.atelier.sound57.chatmoderation')
for rel, changes in {
    'tools/build-sound57.sh': [pkg, ('Atelier-Sound-57-OpenGLES.apk', 'Atelier-57-Chat-Moderation-OpenGLES.apk')],
    'project/export_presets.cfg': [pkg, ('name="0.9.23-sound-test"', 'name="0.9.23-chat-moderation-test"'), ('name="Atelier №57 · Звуки Ателье"', 'name="Atelier №57 · Модерация чата"')],
}.items():
    p = root / rel
    data = p.read_bytes()
    for old, new in changes:
        a, b = old.encode(), new.encode()
        if data.count(a) != 1 or b in data:
            raise SystemExit(f'Unexpected template content: {rel}: {old}')
        data = data.replace(a, b, 1)
    p.write_bytes(data)
# Run social/world/streaming/donation/moderation regressions before APK export.
# Test scripts and disposable saves are outside the packaged project.
helper = root / 'tools/build-sound57.sh'
old = b'checked "$TMP/export.log" '
test = b'''social_qa() (
 name=$1
 script=$2
 profile="$TMP/$name"
 export HOME="$profile" XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
 mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
 log="$TMP/$name.log"
 if ! timeout 120 "$G" --headless --path "$TMP/project" --audio-driver Dummy --resolution 1280x720 --fixed-fps 60 --script "$BASE/tests/57/$script.gd" >"$log" 2>&1 || grep -Eq '^SCRIPT ERROR:|^SHADER ERROR:|^ERROR:' "$log"; then
  cat "$log"
  return 1
 fi
 cat "$log"
)
social_qa social57-model social_platforms
social_qa social57-world social_world
social_qa livebroadcast57-chat streaming_chat
social_qa streamdonations57-model donations_model
social_qa chatmoderation57-model moderation_model
'''
data = helper.read_bytes()
if data.count(old) != 1:
    raise SystemExit('Unexpected build helper export/test hook.')
helper.write_bytes(data.replace(old, test + old, 1))
PY
export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Android SDK missing}}"
export ANDROID_BUILD_TOOLS="$ANDROID_HOME/build-tools/35.0.0"
if ! test -x "$ANDROID_BUILD_TOOLS/apksigner"; then sdkmanager 'build-tools;35.0.0'; fi
if ! test -x "$ANDROID_HOME/platform-tools/adb"; then sdkmanager platform-tools; fi
if [[ -n ${GODOT_451:-} || -n ${GODOT_451_ANDROID_TEMPLATE:-} ]]; then
  # Optional for local verification; require the exact verified Godot 4.5.1 files.
  printf '%s  %s\n' 'db07cae7de644278a1884d4552bdf2bca3f5d30131b18faf3a0c4d730080b199' "${GODOT_451:?}" \
    '5c65ea869de294d14738371089b38d2ccf6a101e904e79a1df9f9db37b237711' "${GODOT_451_ANDROID_TEMPLATE:?}" | sha256sum -c -
  GODOT="$GODOT_451"
  cp -- "$GODOT_451_ANDROID_TEMPLATE" "$XDG_DATA_HOME/godot/export_templates/4.5.1.stable/android_release.apk"
else
  base=https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable
  curl -fLsS --retry 2 "$base/Godot_v4.5.1-stable_linux.x86_64.zip" -o "$tools/godot.zip" &
  godot_pid=$!
  curl -fLsS --retry 2 "$base/Godot_v4.5.1-stable_export_templates.tpz" -o "$tools/templates.tpz" &
  templates_pid=$!
  wait "$godot_pid"
  printf '%s  %s\n' '5bccbed65a94b82c7c319fdb15719ee8113a6e503976cc54e16f1c61fe95f3d74e5e40b8449b5bb89ff7f424574c20af01a4f5ef08b389e4dc338b245185b0b9' "$tools/godot.zip" | sha512sum -c -
  unzip -oq "$tools/godot.zip" -d "$tools"
  GODOT="$tools/Godot_v4.5.1-stable_linux.x86_64"
  wait "$templates_pid"
  printf '%s  %s\n' '8a65c73541184fbcf1a7afedb37c9c15ed0f3babdaafe36ff47ccc515548ac84bc7563ba5b94c253e6085b121ac608b7e03d35dfc0b2c8c690a646a8755b57e5' "$tools/templates.tpz" | sha512sum -c -
  unzip -p "$tools/templates.tpz" templates/android_release.apk >"$XDG_DATA_HOME/godot/export_templates/4.5.1.stable/android_release.apk"
  rm "$tools/godot.zip" "$tools/templates.tpz"
fi
java_home=${JAVA_HOME_17_X64:-${JAVA_HOME:?Java SDK missing}}
export JAVA_HOME="$java_home"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.5.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
EOF
export GODOT OUT_DIR="$work/result"
unset KEY_PASS_FILE
umask 077
export KEYSTORE="$work/chatmoderation57.p12" KEY_ALIAS=chatmoderation57 KS_PASS_FILE="$work/chatmoderation57.pass"
openssl rand -hex 24 >"$KS_PASS_FILE"
"$JAVA_HOME/bin/keytool" -genkeypair -alias "$KEY_ALIAS" -keyalg RSA -keysize 3072 \
  -validity 3650 -storetype PKCS12 -keystore "$KEYSTORE" -storepass:file "$KS_PASS_FILE" \
  -dname 'CN=Blogger Life Chat Moderation 57 Preview'
sh "$work/snapshot/tools/build-sound57.sh" "$work/snapshot"
apk="$OUT_DIR/$apk_name"
badging=$("$ANDROID_BUILD_TOOLS/aapt" dump badging "$apk")
grep -q "^package: name='com.bloggerlife.atelier.sound57.chatmoderation' versionCode='57' versionName='0.9.23-chat-moderation-test'" <<<"$badging"
grep -q "sdkVersion:'26'" <<<"$badging"
grep -q "targetSdkVersion:'35'" <<<"$badging"
grep -Fxq "native-code: 'arm64-v8a' 'armeabi-v7a'" <<<"$badging"
grep -Fxq "  uses-gl-es: '0x30000'" <<<"$badging"
if grep -E '^uses-permission|^application-debuggable' <<<"$badging"; then echo 'Unexpected Android permission (including billing, camera, microphone, SMS or network capability) or debug flag' >&2; exit 1; fi
manifest=$("$ANDROID_BUILD_TOOLS/aapt" dump xmltree "$apk" AndroidManifest.xml)
grep -E 'android:allowBackup\(.*\)=\(type 0x12\)0x0$' <<<"$manifest"
verified=$("$ANDROID_BUILD_TOOLS/apksigner" verify --verbose "$apk")
grep -Fxq 'Verified using v2 scheme (APK Signature Scheme v2): true' <<<"$verified"
grep -Fxq 'Verified using v3 scheme (APK Signature Scheme v3): true' <<<"$verified"
grep -Fxq 'Number of signers: 1' <<<"$verified"
"$ANDROID_BUILD_TOOLS/zipalign" -P 16 -c 4 "$apk"
python3 - "$work/snapshot/project" "$apk" "$source_dir" <<'PY'
from pathlib import Path
import re, subprocess, sys, zipfile
project = Path(sys.argv[1])
with zipfile.ZipFile(sys.argv[2]) as apk:
    assert apk.testzip() is None
    names = set(apk.namelist())
    assert len(names) == len(apk.infolist()), 'duplicate archive names'
    for item in ('lib/arm64-v8a/libgodot_android.so', 'lib/armeabi-v7a/libgodot_android.so', 'assets/project.binary'):
        assert item in names, item
    # Verify every runtime script in the immutable checkout, not just the new ones.
    runtime = [p for p in project.rglob('*.gd') if p.relative_to(project).parts[0] not in ('tests', '.godot')]
    assert len(runtime) >= 80, len(runtime)
    for p in runtime:
        key = 'assets/'+p.relative_to(project).as_posix()
        assert apk.read(key) == p.read_bytes(), key
    # Preserve donations, broadcast, social apps, messages, motion, transfer and hygiene entry points.
    for keep in ('career/donations57.gd', 'career/phone_donations57.gd', 'career/live_chat_library57.gd', 'career/stream_webcam57.gd', 'career/social_platforms57.gd', 'career/social_platforms_view57.gd', 'career/messages57.gd', 'career/bed_motion.gd', 'career/wardrobe_motion.gd', 'career/desk_motion.gd', 'career/room_actions.gd', 'career/game.gd', 'career/closet.gd', 'career/portable_save.gd', 'audio/portable_save_panel.gd', 'career/bath_towel.gd', 'career/bath_towel.gdshader'):
        assert 'assets/'+keep in names, keep
    changed = subprocess.check_output(['git', '-C', sys.argv[3], 'diff', '--diff-filter=ACMRT', '--name-only', '-z', 'c78e8e9b979afef3a7279dab6d220135c99970b7', 'HEAD', '--', 'project']).decode().split('\0')
    tracked = [p.removeprefix('project/') for p in changed if p and not p.startswith('project/tests/')]
    changed_runtime = [p for p in tracked if p.endswith(('.gd', '.gdshader', '.gdshaderinc'))]
    moderation = 'career/live_moderation57.gd'
    moderation_code = {moderation, 'career/social_platforms_view57.gd'}
    assert moderation_code <= set(changed_runtime), 'missing exact moderation runtime or integrated social view source'
    bridges = [p for p in changed_runtime if p.endswith('.gd') and p != moderation]
    assert any('res://'+moderation in (project/p).read_text(encoding='utf-8') for p in bridges), 'no runtime link to the moderation script'
    for p in changed_runtime:
        assert apk.read('assets/'+p) == (project/p).read_bytes(), p

    def verify_resource(rel):
        raw = 'assets/'+rel
        # The application may bundle the file itself, re-encode it, or import it.
        for ext in ('.import', '.remap'):
            key = raw+ext
            if key not in names:
                continue
            doc = apk.read(key).decode('utf-8')
            targets = re.findall(r'(?m)^path(?:\.[\w-]+)?="res://([^"\n]+)"', doc)
            assert targets, f'no exported destination in {key}'
            for dest in targets:
                assert 'assets/'+dest in names and apk.getinfo('assets/'+dest).file_size > 0, (key, dest)
            return
        assert apk.read(raw) == (project/rel).read_bytes(), rel

    # Changed Godot resources/rigs and texture or audio sources must resolve, too.
    asset_ext = {'.tscn', '.tres', '.res', '.scn', '.anim', '.png', '.svg', '.webp', '.jpg', '.jpeg',
                 '.wav', '.ogg', '.mp3', '.gltf', '.glb', '.blend', '.fbx', '.obj', '.dae', '.ttf', '.otf'}
    changed_assets = {
        str(Path(p).with_suffix('')) if p.endswith('.import') else p
        for p in tracked
        if Path(str(Path(p).with_suffix('')) if p.endswith('.import') else p).suffix.lower() in asset_ext
    }
    social_art = {f'data/ui57/social/{app}{form}.svg' for app in ('kadr', 'iskra', 'lenta', 'efir') for form in ('', '_cover')}
    broadcast_art = {f'data/ui57/social/efir_cam_{variant}.svg' for variant in ('frame', 'offline', 'header')}
    donations_art = {'data/ui57/phone/donations.svg'}
    moderation_art = {'data/ui57/social/efir_moderator.svg'}
    assert moderation_art <= changed_assets, f'missing exact moderation artwork changes: {moderation_art - changed_assets}'
    for icon in sorted(social_art | broadcast_art | donations_art | moderation_art):
        assert (project/(icon+'.import')).is_file(), f'missing tracked Godot import sidecar: {icon}'
        assert 'assets/'+icon+'.import' in names or 'assets/'+icon+'.remap' in names, f'no exported Godot remap: {icon}'
    for p in sorted(changed_assets | social_art | broadcast_art | donations_art | moderation_art):
        verify_resource(p)
    print(f'Verified {len(runtime)} gameplay scripts, {len(changed_runtime)} changed scripts/shaders, {len(changed_assets)} changed compiled/imported resources.')
    for p in (project/'data/ui57').rglob('*.svg.import'):
        key = 'assets/'+p.relative_to(project).as_posix()
        info = apk.read(key).decode()
        dest = info.split('path="res://', 1)[1].split('"', 1)[0]
        assert 'assets/'+dest in names, dest
    for key in names:
        assert key not in ('assets/SOCIAL-PLATFORMS57-RU.md', 'assets/LIVE-BROADCAST57-RU.md', 'assets/tests/57/social_platforms.gd', 'assets/tests/57/social_world.gd', 'assets/tests/57/streaming_chat.gd', 'assets/STREAM-DONATIONS57-RU.md', 'assets/tests/57/donations_model.gd', 'assets/LIVE-MODERATION57-RU.md', 'assets/tests/57/moderation_model.gd'), 'non-runtime release material in APK'
        assert not key.lower().endswith(('.p12', '.jks', '.keystore', 'export_credentials.cfg', 'atelier_life56.a', 'atelier_life56.b')), key
print('Fictional chat moderation and retained donations, webcam, social platforms, messages, motions, hygiene and career gameplay, imported artwork, both Android ABIs and APK ZIP verified.')
PY
mv -- "$apk" "$out/$apk_name"
(cd "$out" && sha256sum "$apk_name" >SHA256SUMS.txt)
