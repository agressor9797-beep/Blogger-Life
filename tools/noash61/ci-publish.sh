#!/usr/bin/env bash
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${GITHUB_REPOSITORY:-} == agressor9797-beep/Blogger-Life && ${GITHUB_REF:-} == refs/heads/publish/no-ash61 ]]
base=66e164f595548f2fdc9a43824cd0a60399d15120
branch=feature/no-ash61
tag=atelier-v0.9.27-no-ash-preview.1
out="${RUNNER_TEMP:?}/noash61-release"
workflow=.github/workflows/no-ash61-release.yml
test "$(git rev-parse HEAD^)" = "$base"
test "$(git rev-parse HEAD)" = "$(cat "$out/verification/source-commit.txt")"
files=(Atelier-61-No-Ash-Android.apk Atelier-61-No-Ash-Windows-x86_64.zip Atelier-61-No-Ash-Linux-x86_64.zip)
for file in "${files[@]}"; do test -s "$out/$file"; done
if gh release view "$tag" --repo "$GITHUB_REPOSITORY" >/dev/null 2>&1; then
  echo 'Refusing to overwrite an existing release.' >&2
  exit 1
fi
export GIT_INDEX_FILE="$RUNNER_TEMP/noash61-canonical.index"
test ! -e "$GIT_INDEX_FILE"
git read-tree HEAD
git update-index --force-remove -- "$workflow"
{ echo '# SHA-256 manifest of the source tree, excluding this manifest.'; git ls-files -z | sort -z | while IFS= read -r -d '' f; do
  if [[ "$f" != CONTENTS-SHA256.txt ]]; then sha256sum -- "$f"; fi
done; } > "$RUNNER_TEMP/noash61-source.sums"
manifest=$(git hash-object -w -- "$RUNNER_TEMP/noash61-source.sums")
git update-index --add --cacheinfo "100644,$manifest,CONTENTS-SHA256.txt"
tree=$(git write-tree)
date=$(git show -s --format=%cI HEAD)
commit=$(GIT_AUTHOR_NAME='Blogger Life Release' GIT_AUTHOR_EMAIL='41898282+github-actions[bot]@users.noreply.github.com' \
  GIT_COMMITTER_NAME='Blogger Life Release' GIT_COMMITTER_EMAIL='41898282+github-actions[bot]@users.noreply.github.com' \
  GIT_AUTHOR_DATE="$date" GIT_COMMITTER_DATE="$date" \
  git commit-tree "$tree" -p "$base" -m 'Remove Ash from Atelier 60 and release test build 61')
source_zip=Blogger-Life-Atelier-61-Full-Source.zip
git archive --format=zip --prefix=Blogger-Life-Atelier-61/ -o "$out/$source_zip" "$commit"
unzip -tq "$out/$source_zip"
git ls-tree -r --name-only "$commit" > "$RUNNER_TEMP/noash61-source.paths"
grep -Eiq '^blender/.*\.blend$' "$RUNNER_TEMP/noash61-source.paths"
grep -Eiq '^project/.*\.(ogg|wav|mp3|flac)$' "$RUNNER_TEMP/noash61-source.paths"
files+=("$source_zip")
(cd "$out"; sha256sum "${files[@]}" > SHA256SUMS.txt; sha256sum -c SHA256SUMS.txt)
existing=$(git ls-remote --heads origin "refs/heads/$branch" | cut -f1)
if [[ -n "$existing" && "$existing" != "$commit" ]]; then echo 'Refusing to overwrite source branch.' >&2; exit 1; fi
if [[ -z "$existing" ]]; then
  git -c credential.helper= -c credential.helper='!gh auth git-credential' push origin "$commit:refs/heads/$branch"
fi
test "$(git ls-remote --heads origin "refs/heads/$branch" | cut -f1)" = "$commit"
cat > "$RUNNER_TEMP/noash61-release-notes.md" <<'NOTES'
Тестовая версия на основе Atelier №60. Ash удалён, «Стрит-сигнал» не добавлен. Старые релизы не изменены.

APK для Android 8.0+, ARM64/ARMv7, OpenGL ES 3. Устанавливается отдельно; для переноса прогресса используйте экспорт и импорт сохранения. На физическом смартфоне не проверено. Архивы Windows и Linux содержат переносимые сборки x86_64; полный архив исходников включает проект Godot 4.5.1, Blender и музыку.
NOTES
(cd "$out"; gh release create "$tag" --repo "$GITHUB_REPOSITORY" --target "$commit" --prerelease \
  --title 'Blogger Life Atelier №61 · Без Ash' --notes-file "$RUNNER_TEMP/noash61-release-notes.md" "${files[@]}" SHA256SUMS.txt)
gh release view "$tag" --repo "$GITHUB_REPOSITORY" --json url,tagName,targetCommitish,assets
