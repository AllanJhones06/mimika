#!/usr/bin/env bash
set -euo pipefail

original=com.allanjhones.mimika.illustrated
app=com.allanjhones.mimika.expanded
adb wait-for-device
adb install original/MIMIKA-v1.4.0-ASSINADO.apk
adb shell svc wifi disable
adb shell svc data disable
adb install dist/MIMIKA-v1.5.0-ASSINADO.apk | tee dist/emulator-test.txt
adb shell pm path "$app"
adb shell pm path "$original"
adb shell am start -W -n "$app/com.allanjhones.mimika.MainActivity" | tee -a dist/emulator-test.txt
grep -F 'Status: ok' dist/emulator-test.txt
sleep 8
adb shell pidof "$app" | tee -a dist/emulator-test.txt
echo 'MIMIKA 1.5 instalada e aberta offline ao lado da 1.4 em Android 15.' | tee -a dist/emulator-test.txt
