#!/usr/bin/env bash
set -euo pipefail
adb wait-for-device
adb shell svc wifi disable
adb shell svc data disable
original=com.allanjhones.mimika
app=com.allanjhones.mimika.edition
if grep -q "'x86_64'" original/badging.txt; then
  adb install original/MIMIKA-v1.0.0.apk
  adb shell pm path "$original" | grep -q 'package:'
  echo 'V1 instalada' | tee dist/emulator-test.txt
else
  echo 'V1 sem ABI x86_64; coexistência verificada apenas pelo ID distinto' | tee dist/emulator-test.txt
fi
adb install dist/MIMIKA-v1.3.0.apk | tee -a dist/emulator-test.txt
adb shell pm path "$app" | grep -q 'package:'
adb logcat -c
adb shell am start -W -n "$app/com.allanjhones.mimika.MainActivity" | tee -a dist/emulator-test.txt
grep -q 'Status: ok' dist/emulator-test.txt
sleep 8
adb shell pidof "$app" | tee -a dist/emulator-test.txt
if grep -q "'x86_64'" original/badging.txt; then
  adb shell pm path "$original" | grep -q 'package:'
  echo 'V1 e V1.3 instaladas simultaneamente' | tee -a dist/emulator-test.txt
fi
echo 'V1.3 instalada e aberta sem rede no emulador' | tee -a dist/emulator-test.txt
