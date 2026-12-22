#!/usr/bin/env bash
set -euo pipefail

umask 077
mkdir -p dist
tmp="$(mktemp -d "${RUNNER_TEMP:-/tmp}/mimika-signing.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
keystore="$tmp/release.keystore"
if [[ -n "${MIMIKA_KEYSTORE_BASE64:-}" ]]; then
  : "${MIMIKA_STORE_PASSWORD:?}" "${MIMIKA_KEY_ALIAS:?}" "${MIMIKA_KEY_PASSWORD:?}"
  printf '%s' "$MIMIKA_KEYSTORE_BASE64" | base64 -d > "$keystore"
  echo persistent > dist/SIGNING-MODE.txt
else
  export MIMIKA_STORE_PASSWORD="$(openssl rand -hex 32)"
  echo "::add-mask::$MIMIKA_STORE_PASSWORD"
  export MIMIKA_KEY_PASSWORD="$MIMIKA_STORE_PASSWORD"
  export MIMIKA_KEY_ALIAS=mimika
  keytool -genkeypair -keystore "$keystore" -storetype PKCS12 \
    -storepass:env MIMIKA_STORE_PASSWORD -keypass:env MIMIKA_KEY_PASSWORD \
    -alias "$MIMIKA_KEY_ALIAS" -keyalg RSA -keysize 3072 -sigalg SHA256withRSA \
    -validity 10000 -dname 'CN=MIMIKA Release,O=MIMIKA,C=BR' -noprompt
  echo one-time-release-key > dist/SIGNING-MODE.txt
fi

apk=dist/MIMIKA-v1.4.1-ASSINADO.apk
tools="$(dirname "$(find "$ANDROID_HOME/build-tools" -name apksigner -type f | sort -V | tail -1)")"
"$tools/zipalign" -P 16 -f 4 build/app/outputs/flutter-apk/app-release.apk "$tmp/aligned.apk"
"$tools/apksigner" sign --ks "$keystore" --ks-key-alias "$MIMIKA_KEY_ALIAS" \
  --ks-pass env:MIMIKA_STORE_PASSWORD --key-pass env:MIMIKA_KEY_PASSWORD \
  --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled true \
  --v4-signing-enabled false --out "$apk" "$tmp/aligned.apk"

"$tools/apksigner" verify --verbose --print-certs "$apk" | tee dist/APK-verification.txt
grep -F 'Verified using v2 scheme (APK Signature Scheme v2): true' dist/APK-verification.txt
grep -F 'Verified using v3 scheme (APK Signature Scheme v3): true' dist/APK-verification.txt
if grep -Ei 'certificate DN:.*Android Debug' dist/APK-verification.txt; then exit 1; fi
"$tools/apksigner" verify --min-sdk-version 24 --max-sdk-version 27 --verbose "$apk" \
  | tee dist/APK-verification-api24.txt
"$tools/apksigner" verify --min-sdk-version 35 --max-sdk-version 35 --verbose "$apk" \
  | tee dist/APK-verification-api35.txt
"$tools/zipalign" -c -P 16 4 "$apk"
unzip -tq "$apk"
"$tools/aapt" dump badging "$apk" | tee -a dist/APK-verification.txt
grep -F "package: name='com.allanjhones.mimika.blue' versionCode='7' versionName='1.4.1'" dist/APK-verification.txt
grep -Fx "application-label:'Mimika 1.4.1'" dist/APK-verification.txt
grep -Fx "sdkVersion:'24'" dist/APK-verification.txt
unzip -Z1 "$apk" > "$tmp/entries.txt"
for abi in armeabi-v7a arm64-v8a x86_64; do
  grep -Fx "lib/$abi/libflutter.so" "$tmp/entries.txt"
  grep -Fx "lib/$abi/libapp.so" "$tmp/entries.txt"
done
for asset in assets/art/*.png; do
  grep -Fqx "assets/flutter_assets/$asset" "$tmp/entries.txt"
done
(cd dist && sha256sum MIMIKA-v1.4.1-ASSINADO.apk > SHA256SUMS.txt)
