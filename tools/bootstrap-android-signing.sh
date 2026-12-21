#!/usr/bin/env bash
# Run once locally by the owner after protecting the GitHub environment.
# Creates a new permanent key only in a NEW directory outside the project;
# never prints the private bundle or password. Do not run for future updates.
set -euo pipefail
test "$#" -ge 1 && test "$#" -le 2 || { echo "usage: $0 /absolute/path/outside/repos [--upload|--write-manual-bundle]" >&2; exit 64; }
mode=${2:-}
if [[ -n "$mode" && "$mode" != --upload && "$mode" != --write-manual-bundle ]]; then exit 64; fi
[[ "$1" == /* ]] || { echo 'Use an absolute private backup directory.' >&2; exit 1; }
out=$(realpath -m "$1")
repo='agressor9797-beep/Blogger-Life'
environment='android-production'
# Avoid accidentally writing private files into any Git checkout.
if git -C "$(dirname "$out")" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo 'Signing files cannot be created inside a Git checkout.' >&2
  exit 1
fi
if [[ "$mode" == --upload ]]; then
  gh auth status --hostname github.com >/dev/null
  # The installation guide requires a pre-created protected environment.
  environment_json=$(gh api "/repos/$repo/environments/$environment")
  python3 -c 'import json,sys; p=json.load(sys.stdin); r=p.get("deployment_branch_policy"); assert r and r.get("custom_branch_policies"), "configure the exact allowed release branch before uploading"; assert any(rule.get("type") == "required_reviewers" for rule in p.get("protection_rules", [])), "configure manual release review before uploading"' <<<"$environment_json"
  allowed=$(gh api --paginate "/repos/$repo/environments/$environment/deployment-branch-policies" --jq '.branch_policies[] | [.name,.type] | @tsv')
  [[ "$allowed" == $'delivery/stable57-apk\tbranch' ]] || {
    echo 'Restrict the environment to the delivery/stable57-apk branch only.' >&2
    exit 1
  }
  registered=$(gh secret list --env "$environment" --repo "$repo" --json name --jq '.[].name')
  if grep -Fxq 'ATELIER_ANDROID_SIGNING' <<<"$registered"; then
    echo 'Existing permanent signing secret; refusing to overwrite it.' >&2
    exit 1
  fi
  registered=$(gh variable list --env "$environment" --repo "$repo" --json name --jq '.[].name')
  if grep -Fxq 'ATELIER_ANDROID_SIGNER_SHA256' <<<"$registered"; then
    echo 'Existing permanent certificate pin; refusing to overwrite it.' >&2
    exit 1
  fi
fi
umask 077
mkdir -m 700 -- "$out"
# Do not auto-remove on errors. Preserve the only copy and refuse reusing the path.
openssl rand -hex 32 >"$out/password"
keytool -genkeypair -alias atelier -keyalg RSA -keysize 3072 -validity 12000 \
  -storetype PKCS12 -keystore "$out/atelier.p12" -storepass:file "$out/password" \
  -dname 'CN=Blogger Life Atelier Android Release'
keytool -exportcert -alias atelier -keystore "$out/atelier.p12" -storetype PKCS12 \
  -storepass:file "$out/password" >"$out/certificate.der"
read -r fingerprint _ < <(sha256sum "$out/certificate.der")
bundle() {
  printf 'ATELIER-SIGNING-1\n'
  base64 -w 0 "$out/atelier.p12"
  printf '\n'
  cat "$out/password"
}
printf '%s\n' "$fingerprint" >"$out/certificate.sha256"
printf 'Public signing certificate SHA-256: %s\n' "$fingerprint"
if [[ "$mode" == --upload ]]; then
  bundle | gh secret set ATELIER_ANDROID_SIGNING --env "$environment" --repo "$repo"
  printf '%s' "$fingerprint" | gh variable set ATELIER_ANDROID_SIGNER_SHA256 --env "$environment" --repo "$repo"
  printf 'Environment secret and public pin were configured.\n'
elif [[ "$mode" == --write-manual-bundle ]]; then
  bundle >"$out/actions-secret.txt"
  printf 'One-time secret file created. Delete it after configuring GitHub.\n'
fi
printf 'Move the password into your password manager and keep a separate encrypted PKCS12 backup. Delete the local plaintext password after storing it securely.\n'
