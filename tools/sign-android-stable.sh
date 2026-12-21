#!/usr/bin/env bash
# Signs an already verified APK. Production has no fallback to another key.
set -euo pipefail
test "$#" -ge 3 && test "$#" -le 4 || { echo "usage: $0 PLAN UNSIGNED.apk SIGNED.apk [--qa]" >&2; exit 64; }
plan=$1
unsigned=$2
signed=$3
shift 3
if (( $# == 1 )) && [[ "$1" != --qa ]]; then exit 64; fi
tool_dir=$(cd "$(dirname "$0")" && pwd)
policy="$tool_dir/android_release_policy.py"
build_tools=${ANDROID_BUILD_TOOLS:?}
java_keytool="${JAVA_HOME:?}/bin/keytool"
signer="${ATELIER_ANDROID_SIGNER_SHA256:?Pinned public certificate SHA-256 missing}"
[[ "$signer" =~ ^[0-9A-Fa-f]{64}$ ]] || { echo 'Invalid expected signature digest format.' >&2; exit 1; }
signer=${signer,,}
: "${ATELIER_ANDROID_SIGNING:?Protected ATELIER_ANDROID_SIGNING secret missing}"
umask 077
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
# Decode in a process with no child programs while the bundle is in its environment.
python3 - "$work" <<'PY'
import base64
import binascii
import os
import re
import sys
from pathlib import Path
lines = os.environ.pop('ATELIER_ANDROID_SIGNING').strip().splitlines()
if len(lines) != 3 or lines[0] != "ATELIER-SIGNING-1" or not re.fullmatch(r"[a-f0-9]{64}", lines[2]) or len(lines[1]) > 46000:
    sys.exit("Protected signing bundle is malformed.")
try:
    key = base64.b64decode(lines[1], validate=True)
except (binascii.Error, ValueError):
    sys.exit("Protected signing bundle is malformed.")
if not 100 <= len(key) <= 34000:
    sys.exit("Protected signing bundle is malformed.")
d = Path(sys.argv[1])
(d/"signing.p12").write_bytes(key)
(d/"password").write_text(lines[2]+"\n", encoding="ascii")
PY
unset ATELIER_ANDROID_SIGNING
python3 "$policy" verify "$plan" --aapt "$build_tools/aapt" --apk "$unsigned" "$@"
"$build_tools/zipalign" -P 16 -c 4 "$unsigned"
if "$build_tools/apksigner" verify "$unsigned" >/dev/null 2>&1; then
  echo 'Signing input already has a verified signature.' >&2
  exit 1
fi
"$java_keytool" -exportcert -alias atelier -keystore "$work/signing.p12" -storetype PKCS12 \
  -storepass:file "$work/password" >"$work/current.der"
read -r digest _ < <(sha256sum "$work/current.der")
[[ "$digest" == "$signer" ]] || { echo 'Signing certificate does not match permanent SHA-256 pin; refusing to sign.' >&2; exit 1; }
"$build_tools/apksigner" sign --v4-signing-enabled false --ks "$work/signing.p12" --ks-type PKCS12 \
  --ks-key-alias atelier --ks-pass "file:$work/password" --out "$work/signed.apk" "$unsigned"
verified=$("$build_tools/apksigner" verify --verbose --print-certs "$work/signed.apk")
grep -Fxq 'Verified using v2 scheme (APK Signature Scheme v2): true' <<<"$verified"
grep -Fxq 'Verified using v3 scheme (APK Signature Scheme v3): true' <<<"$verified"
grep -Fxq 'Number of signers: 1' <<<"$verified"
grep -Fxq "Signer #1 certificate SHA-256 digest: $signer" <<<"$verified"
"$build_tools/zipalign" -P 16 -c 4 "$work/signed.apk"
python3 "$policy" verify "$plan" --aapt "$build_tools/aapt" --apk "$work/signed.apk" "$@"
test ! -e "$signed"
mv -- "$work/signed.apk" "$signed"
printf 'APK signing certificate SHA-256 verified: %s\n' "$signer"
