#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"
image='system-images;android-34;google_apis;x86_64'
sdkmanager --install emulator "$image" >/dev/null
export ANDROID_AVD_HOME="$RUNNER_TEMP/avd"
mkdir -p "$ANDROID_AVD_HOME"
echo no | avdmanager create avd -f -n reflection -p "$ANDROID_AVD_HOME/reflection.avd" -k "$image" -d pixel_5
# Some command-line tools write the locator to a separate preferences directory.
test -s "$ANDROID_AVD_HOME/reflection.avd/config.ini"
printf 'avd.ini.encoding=UTF-8\npath=%s/reflection.avd\ntarget=android-34\n' "$ANDROID_AVD_HOME" > "$ANDROID_AVD_HOME/reflection.ini"
emulator -list-avds | grep -x reflection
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
