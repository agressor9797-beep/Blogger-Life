#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
sdk="${ANDROID_HOME:-../sdk}"
bt="${BUILD_TOOLS:-$sdk/build-tools/35.0.0}"
platform="${ANDROID_JAR:-$sdk/platforms/android-35/android.jar}"
[[ -e $bt/aapt ]] || bt="$sdk/android-15"
[[ -e $platform ]] || platform="$sdk/android-35/android.jar"
mkdir -p build/classes build/out
if command -v javac >/dev/null; then
  javac -source 8 -target 8 -bootclasspath "$platform" -d build/classes android/Studio.java
else
  java -jar "$sdk/ecj.jar" -1.8 -proc:none -bootclasspath "$platform" -d build/classes android/Studio.java
fi
"$bt/d8" --min-api 26 --lib "$platform" --output build/out build/classes/com/bloggerlife/studio/*.class
"$bt/aapt" package -f -M android/AndroidManifest.xml -I "$platform" -S android/res -A www -F build/unsigned.apk -0 glb build/out
"$bt/zipalign" -f 4 build/unsigned.apk build/aligned.apk
# Keep the debug keystore and its random password local. Existing keys may
# use a password supplied through the environment or an interactive prompt.
umask 077
password_file=build/debug.pass
if [[ -z "${BLOGGER_DEBUG_PASSWORD:-}" ]]; then
  if [[ -f "$password_file" ]]; then
    BLOGGER_DEBUG_PASSWORD=$(cat "$password_file")
  elif [[ -f build/debug.p12 ]]; then
    read -r -s -p "Пароль локального отладочного ключа: " BLOGGER_DEBUG_PASSWORD
    printf '\n'
  else
    BLOGGER_DEBUG_PASSWORD=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')
    printf '%s\n' "$BLOGGER_DEBUG_PASSWORD" > "$password_file"
  fi
fi
export BLOGGER_DEBUG_PASSWORD
if [[ ! -f build/debug.p12 ]]; then
  keytool -genkeypair -alias editor -keyalg RSA -keysize 2048 -validity 3650 -storetype PKCS12 -keystore build/debug.p12 -storepass:env BLOGGER_DEBUG_PASSWORD -dname "CN=Blogger Life Debug"
fi
"$bt/apksigner" sign --ks build/debug.p12 --ks-pass env:BLOGGER_DEBUG_PASSWORD --out BloggerLife-Studio.apk build/aligned.apk
unset BLOGGER_DEBUG_PASSWORD
"$bt/apksigner" verify --verbose BloggerLife-Studio.apk
"$bt/aapt" dump badging BloggerLife-Studio.apk | head -15
