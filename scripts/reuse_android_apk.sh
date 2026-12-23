#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-only
# PR-only reuse of an APK from the successful main push for the exact base.
# Missing, expired, invalid or incompatible candidates fall back to a fresh build.
set -euo pipefail
echo 'reused=false' >> "$GITHUB_OUTPUT"
[[ "$GITHUB_EVENT_NAME" == pull_request ]] || exit 0
base=$(python3 scripts/android_ci.py --reusable-base)
[[ -n "$base" ]] || exit 0
run=$(gh api --method GET "repos/$GITHUB_REPOSITORY/actions/workflows/release.yml/runs" \
    -f head_sha="$base" -f event=push -f status=success -f per_page=10 \
    --jq '[.workflow_runs[] | select(.head_branch == "main" and .event == "push" and .conclusion == "success" and .head_sha == "'"$base"'")][0].id // empty') || exit 0
[[ "$run" =~ ^[0-9]+$ ]] || exit 0
directory=$(mktemp -d "$RUNNER_TEMP/android-candidate.XXXXXXXX")
trap 'rm -rf "$directory"' EXIT
if gh run download "$run" --repo "$GITHUB_REPOSITORY" --name candidate --dir "$directory" &&
   [[ -f "$directory/candidate.apk" ]] &&
   bash scripts/verify_android_apk.sh "$directory/candidate.apk"; then
    cp "$directory/candidate.apk" candidate.apk
    echo 'reused=true' >> "$GITHUB_OUTPUT"
    echo "base_run=$run" >> "$GITHUB_OUTPUT"
    echo "Reused verified candidate from exact main base run $run"
fi
