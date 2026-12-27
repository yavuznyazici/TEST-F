#!/usr/bin/env bash
set -euo pipefail
apk=build/app/outputs/flutter-apk/app-release.apk
bt=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d ! -name '*-*' | sort -V | tail -1)
if [[ -n "${TEST_F_SIGNING:-}" ]]; then
  umask 077
  ks=$(mktemp)
  trap 'rm -f "$ks"' EXIT
  export STOREPASS="${TEST_F_SIGNING%%:*}"
  printf '%s' "${TEST_F_SIGNING#*:}" | base64 -d > "$ks"
  unset TEST_F_SIGNING
  out=TEST-F.apk
  id=com.yavuznailyazici.testf
  "$bt/apksigner" sign --ks "$ks" --ks-type PKCS12 --ks-pass env:STOREPASS --key-pass env:STOREPASS --out "$out" "$apk"
  unset STOREPASS
else
  out=TEST-F-Demo.apk
  id=com.yavuznailyazici.testf.preview
  cp "$apk" "$out"
  echo "::warning::Demo only. Use TEST_F_SIGNING for permanent installation."
fi
"$bt/apksigner" verify --print-certs "$out"
"$bt/aapt" dump badging "$out" > build/badging.txt
grep -F "package: name='$id'" build/badging.txt
if grep -F "android.permission.INTERNET" build/badging.txt;then exit 1;fi
