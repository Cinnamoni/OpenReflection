#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# Run after tests or APK verification, before saving the corresponding SDK.
set -euo pipefail
root="${FLUTTER_ROOT:?Flutter SDK not installed}"
test -x "$root/bin/flutter"
du -sh "$root/.git" "$root/bin/cache" || true
case "${1:-widget}" in
  widget) find "$root/bin/cache/artifacts/engine" -mindepth 1 -maxdepth 1 -type d -name 'android-*' -exec rm -rf {} + ;;
  android) ;; # Keep every Android engine artifact.
  *) exit 2 ;;
esac
rm -rf "$root/bin/cache/flutter_web_sdk"

# Preserve the exact checkout, tag and branch, but avoid transferring the
# full Flutter Git history to every ephemeral CI runner.
if [[ "$(git -C "$root" rev-parse --is-shallow-repository)" == false ]] &&
   [[ "$(git -C "$root" rev-parse HEAD)" == "$(git -C "$root" rev-parse 'refs/tags/3.24.5^{commit}')" ]]; then
  temp="$(mktemp -d)"
  trap 'rm -rf "$temp"' EXIT
  revision="$(git -C "$root" rev-parse HEAD)"
  branch="$(git -C "$root" symbolic-ref --quiet --short HEAD || true)"
  origin="$(git -C "$root" remote get-url origin)"
  if git clone --quiet --depth 1 --single-branch --branch 3.24.5 "file://$root" "$temp/sdk" &&
     [[ "$(git -C "$temp/sdk" rev-parse HEAD)" == "$revision" ]]; then
    if [[ -n "$branch" ]]; then
      git -C "$temp/sdk" switch --quiet -c "$branch"
    fi
    git -C "$temp/sdk" remote set-url origin "$origin"
    git -C "$temp/sdk" describe --tags --exact-match HEAD | grep -Fx '3.24.5'
    mv "$root/.git" "$temp/original-git"
    mv "$temp/sdk/.git" "$root/.git"
    # Keep the original Git metadata if Flutter does not report the pinned
    # framework version and revision after the replacement.
    if ! "$root/bin/flutter" --version --machine | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["frameworkVersion"]=="3.24.5" and d["frameworkRevision"]==sys.argv[1]' "$revision"; then
      rm -rf "$root/.git"
      mv "$temp/original-git" "$root/.git"
      echo "Kept full Git history: shallow SDK version check failed"
    fi
  else
    echo "Kept full Git history: could not create verified shallow clone"
  fi
fi
du -sh "$root/.git" "$root/bin/cache" || true
