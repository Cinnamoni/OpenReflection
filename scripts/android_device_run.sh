#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
image='system-images;android-34;google_apis;x86_64'
sdkmanager --install emulator "$image" >/dev/null
echo no | avdmanager create avd -f -n reflection -k "$image" -d pixel_5
if [[ ! -w /dev/kvm ]]; then sudo chown "$USER" /dev/kvm; fi
emulator -avd reflection -no-window -no-audio -no-snapshot -no-boot-anim -gpu swiftshader_indirect >"$RUNNER_TEMP/emulator.log" 2>&1 &
device=$!
trap 'kill "$device" 2>/dev/null || true' EXIT
for attempt in {1..120}; do
  if ! kill -0 "$device"; then tail -60 "$RUNNER_TEMP/emulator.log"; exit 1; fi
  if [[ "$(adb -e shell getprop sys.boot_completed 2>/dev/null || true)" = 1 ]]; then break; fi
  sleep 2
done
test "$(adb -e shell getprop sys.boot_completed)" = 1
adb -e shell input keyevent KEYCODE_WAKEUP
adb -e shell wm dismiss-keyguard
python3 scripts/android_device_check.py "$RUNNER_TEMP/standard.apk" "$RUNNER_TEMP/optimized.apk"
