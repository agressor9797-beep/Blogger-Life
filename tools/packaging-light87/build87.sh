#!/bin/sh
# Paths to signing credentials are supplied by the build owner, never distributed.
set -eu
if [ "$#" -ne 4 ]; then echo "Usage: build87.sh Native86.apk old-project new-project new-output.apk" >&2; exit 64; fi
: "${ANDROID_BUILD_TOOLS:?}" "${KEYSTORE:?}" "${KEY_ALIAS:?}" "${KS_PASS_FILE:?}"
[ ! -e "$4" ] || { echo "Output already exists" >&2;exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd); umask 077; TEMPDIR=$(mktemp -d)
trap 'rm -f "$TEMPDIR/unsigned.apk" "$TEMPDIR/candidate.apk";rmdir "$TEMPDIR"' EXIT
python3 "$HERE/pack87.py" "$1" "$2" "$3" "$TEMPDIR/unsigned.apk"
"$ANDROID_BUILD_TOOLS/zipalign" -c -P 16 4 "$TEMPDIR/unsigned.apk"
"$ANDROID_BUILD_TOOLS/apksigner" sign --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" --ks-pass "file:$KS_PASS_FILE" --min-sdk-version 24 --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true --v4-signing-enabled false --out "$TEMPDIR/candidate.apk" "$TEMPDIR/unsigned.apk"
"$ANDROID_BUILD_TOOLS/apksigner" verify --min-sdk-version 23 --verbose --print-certs "$TEMPDIR/candidate.apk"
"$ANDROID_BUILD_TOOLS/zipalign" -c -P 16 4 "$TEMPDIR/candidate.apk"
python3 "$HERE/verify87.py" "$1" "$2" "$3" "$TEMPDIR/candidate.apk"
python3 "$HERE/verify_manifest.py" "$1" "$TEMPDIR/candidate.apk"
mv "$TEMPDIR/candidate.apk" "$4"
