#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
apk=$1
unzip -tq "$apk"
cmp <(unzip -p "$apk" org/openreflection/handoff/skipper.bin) android/app/src/main/resources/org/openreflection/handoff/skipper.bin
for lut in ideal refined; do
  cmp <(unzip -p "$apk" "org/openreflection/handoff/$lut.bin") "android/app/src/main/resources/org/openreflection/handoff/$lut.bin"
done
tools="$ANDROID_HOME/build-tools/$(ls "$ANDROID_HOME/build-tools" | sort -V | tail -1)"
"$tools/aapt" dump badging "$apk" > "$RUNNER_TEMP/app.txt"
grep -F "package: name='org.openreflection.hybrid'" "$RUNNER_TEMP/app.txt"
grep -F "versionName='$OR_VERSION_NAME'" "$RUNNER_TEMP/app.txt"
grep -F "versionCode='$OR_VERSION_CODE'" "$RUNNER_TEMP/app.txt"
python3 - "$apk" <<'PY'
import hashlib
import sys
import zipfile
with zipfile.ZipFile(sys.argv[1]) as apk:
    aot = hashlib.sha256(apk.read("lib/arm64-v8a/libapp.so")).hexdigest()
    files = hashlib.sha256()
    for name in sorted(apk.namelist()):
        if name.startswith("assets/flutter_assets/") and not name.endswith("/"):
            files.update(name.encode() + b"\0")
            files.update(hashlib.sha256(apk.read(name)).digest())
    print("[android-ci] Flutter AOT SHA-256:", aot)
    print("[android-ci] Flutter assets SHA-256:", files.hexdigest())
PY
