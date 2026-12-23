# SPDX-License-Identifier: GPL-3.0-only
"""Select cache maintenance for a trusted main build; never write PR caches."""
import os
import re
import subprocess
from pathlib import PurePosixPath

def dependency_input(path):
    p = PurePosixPath(path)
    return (path in {"pubspec.yaml", "pubspec.lock", "scripts/reviewed.sha256"}
            or path.startswith(".github/")
            or (path.startswith("android/") and
                (p.suffix in {".gradle", ".kts", ".properties", ".lock"}
                 or path.startswith("android/gradle/"))))

def changes(before):
    if not re.fullmatch(r"[0-9a-f]{40}", before) or before == "0" * 40:
        return None
    try:
        if subprocess.run(["git", "cat-file", "-e", before + "^{commit}"],
                          capture_output=True).returncode:
            subprocess.run(["git", "fetch", "--no-tags", "--depth=1", "origin", before],
                           check=True)
        data = subprocess.check_output(["git", "diff", "--name-only", "--no-renames",
                                        "-z", before, "HEAD"])
        return [os.fsdecode(p) for p in data.split(b"\0") if p]
    except (OSError, subprocess.CalledProcessError):
        return None

def cache_policy(event, ref, run_number, paths):
    if ref != "refs/heads/main" or event not in {"push", "workflow_dispatch"}:
        return True, "never"
    if event == "workflow_dispatch" or run_number % 10 == 0:
        return False, "on-success"
    if paths is None or any(dependency_input(p) for p in paths):
        return False, "never"
    return True, "never"

if __name__ == "__main__":
    event = os.environ["GITHUB_EVENT_NAME"]
    ref = os.environ["GITHUB_REF"]
    paths = changes(os.environ.get("BEFORE", "")) if event == "push" and ref == "refs/heads/main" else None
    read_only, cleanup = cache_policy(event, ref, int(os.environ["GITHUB_RUN_NUMBER"]), paths)
    print(f"Gradle cache read-only={read_only}, cleanup={cleanup}")
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        print("read_only=" + str(read_only).lower(), file=output)
        print("cleanup=" + cleanup, file=output)
