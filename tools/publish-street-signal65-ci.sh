#!/usr/bin/env bash
# GitHub staging workflow only. Publish the exact source tree and verified builds in this repository.
set -euo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == 'agressor9797-beep/Blogger-Life' && "${GITHUB_REF:-}" == 'refs/heads/delivery/street-signal65-build' ]]
base=b3f3bcd12836a067cb864ec887f6c12d42cbdd3c
branch=feature/street-signal65
tag=atelier-v0.9.23-street-signal-v6.5-preview.1
git cat-file -e "$base^{commit}"
test "$(git rev-parse HEAD^)" = "$base"
incoming=release-data/street65
# Fixed locations only. Every byte must match the approved local asset before any build or source ref.
asset=project/data/atelier57/street-v65.glb
art=blender/wardrobe/Street-Signal-V6.5-One.blend
mkdir -p "$(dirname "$asset")" "$(dirname "$art")"
cat "$incoming"/glb.part-* >"$asset"
cat "$incoming"/blend.part-* >"$art"
printf '%s  %s\n' \
   2e484defc05d814661120b0240a4c1ff120d86171d5bc75ef53666480a3aada7 "$asset" \
   f97d74f52afcde1f797d6e0c029d614b5d305e3cfa48e0aaa8037678716da1a3 "$art" | sha256sum -c
test ! -e project/data/atelier57/02_Ash.glb
test ! -e project/data/atelier57/ash_preview.png

tmp="$(mktemp -d "${RUNNER_TEMP:?}/street65-ci.XXXXXXXX")"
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

# Reuse tested local export script. The isolated keystore is created inside runner scratch, never committed.
export GODOT_TEMPLATE_XDG_DATA="$XDG_DATA_HOME"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
bash tools/street65/build-street65.sh "$PWD" "$tmp/output" all

# Canonical source branch excludes the temporary parts and this privileged staging workflow.
git rm -q -r --cached -- "$incoming" .github/workflows/street-signal65-release.yml
git add -- "$asset" "$art"
python3 - <<'PYCRC'
from pathlib import Path
import hashlib, subprocess
tracked = subprocess.check_output(["git", "ls-files", "-z"]).split(b"\0")
manifest = Path("CONTENTS-SHA256.txt")
with manifest.open("w", encoding="utf-8", newline="\n") as out:
    for name in sorted(p for p in tracked if p and p != b"CONTENTS-SHA256.txt"):
        file = Path(name.decode("utf-8"))
        with file.open("rb") as f:
            out.write(f"{hashlib.file_digest(f, 'sha256').hexdigest()}  {file.as_posix()}\n")
PYCRC
sha256sum -c --quiet CONTENTS-SHA256.txt
git add -- CONTENTS-SHA256.txt
tree="$(git write-tree)"
date="$(git show -s --format=%cI HEAD)"
commit="$(GIT_AUTHOR_NAME='Blogger Life Release' GIT_AUTHOR_EMAIL='41898282+github-actions[bot]@users.noreply.github.com' \
  GIT_COMMITTER_NAME='Blogger Life Release' GIT_COMMITTER_EMAIL='41898282+github-actions[bot]@users.noreply.github.com' \
  GIT_AUTHOR_DATE="$date" GIT_COMMITTER_DATE="$date" \
  git commit-tree "$tree" -p "$base" -m 'Replace Ash with Street Signal V6.5 in the 10000 RUB clothing shop')"
existing="$(git ls-remote --heads origin "refs/heads/$branch" | cut -f1)"
if [[ -n "$existing" && "$existing" != "$commit" ]]; then
  echo 'Destination branch already has another revision; refusing overwrite.' >&2; exit 1
fi
if [[ -z "$existing" ]]; then git push origin "$commit:refs/heads/$branch"; fi
test "$(git ls-remote --heads origin "refs/heads/$branch" | cut -f1)" = "$commit"

# Reproducible project/Blender/music snapshot; authoring files are never replaced with export artifacts.
git archive --format=zip --prefix=Blogger-Life-Street-Signal-V6.5/ "$commit" >"$tmp/output/Blogger-Life-Street-Signal-V6.5-Source.zip"
cd "$tmp/output"
sha256sum Atelier-57-Street-Signal-V6.5-Android.apk Atelier-57-Street-Signal-V6.5-Windows-x86_64.zip Atelier-57-Street-Signal-V6.5-Linux-x86_64.zip Blogger-Life-Street-Signal-V6.5-Source.zip > SHA256SUMS.txt
cat > "$tmp/notes.md" <<'NOTES'
«Стрит-сигнал» V6.5 заменяет комплект Ash в новой сборке. Смартфон → «Одежда» → «Комплекты»: 10 000 ₽ игровой валюты за весь комплект. После покупки он доступен в шкафу. Фигура One не меняется.

Android 8.0+, ARM64/ARMv7, OpenGL ES 3. Этот тестовый пакет устанавливается отдельно и использует собственные сохранения. Для переноса карьеры воспользуйтесь экспортом и импортом сохранения. На физическом Android не проверено. Тестовый стартовый баланс новых карьер 100 000 ₽, имеющиеся балансы не меняются.

Полные исходники Godot 4.5.1, Blender, ресурсы и музыка включены отдельно. Доступны версии для Windows x86_64 и Linux x86_64. SHA-256 всех файлов приведены в SHA256SUMS.txt.
NOTES
if gh release view "$tag" --repo "$GITHUB_REPOSITORY" >/dev/null 2>&1; then
  echo 'Release already exists; refusing to overwrite artifacts.' >&2
  exit 1
fi
gh release create "$tag" --repo "$GITHUB_REPOSITORY" --target "$commit" --prerelease \
  --title 'Blogger Life Atelier №57 · Стрит-сигнал V6.5' --notes-file "$tmp/notes.md" \
  Atelier-57-Street-Signal-V6.5-Android.apk Atelier-57-Street-Signal-V6.5-Windows-x86_64.zip Atelier-57-Street-Signal-V6.5-Linux-x86_64.zip Blogger-Life-Street-Signal-V6.5-Source.zip SHA256SUMS.txt
gh release view "$tag" --repo "$GITHUB_REPOSITORY" --json url,tagName,targetCommitish,assets
