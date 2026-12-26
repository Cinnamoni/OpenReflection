# SPDX-License-Identifier: GPL-3.0-only
"""Select cache maintenance for a trusted main build; never write PR caches."""
import hashlib
import json
import os
import re
import subprocess
import sys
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

def package_key(data):
    # Pub writes a new generation timestamp on every resolution. It carries no
    # dependency information. Preserve every other field, including root URIs.
    normalized = dict(data)
    normalized.pop("generated", None)
    return hashlib.sha256(json.dumps(normalized, sort_keys=True,
                                    separators=(",", ":")).encode()).hexdigest()

def non_application_change(path):
    p = PurePosixPath(path)
    return (path == "README.md"
            or (path.startswith("docs/") and p.suffix == ".md")
            or (path.startswith("tests/") and p.suffix == ".java")
            or (path.startswith("test/") and p.suffix == ".dart")
            or path in {"scripts/test-java.sh", "scripts/run_java_tests.py",
                        "scripts/test_android_ci.py", "scripts/test_java_ci.py",
                        "scripts/test_flutter_ci.py", "scripts/run_flutter_tests.py",
                        "scripts/java_ci.py", "scripts/java_regression_manifest.py",
                        "scripts/flutter_regression_manifest.py"})

def reusable_paths(paths):
    return bool(paths) and all(non_application_change(p) for p in paths)

def eligible_base(base):
    # Only the base of the merge commit being tested can supply a candidate.
    if not re.fullmatch(r"[0-9a-f]{40}", base):
        return False
    try:
        parent = subprocess.check_output(["git", "rev-parse", "HEAD^1"], text=True).strip()
        return parent == base and reusable_paths(changes(base))
    except (OSError, subprocess.CalledProcessError):
        return False

if __name__ == "__main__":
    if sys.argv[1:] == ["--package-key"]:
        with open(".dart_tool/package_config.json", encoding="utf-8") as input_file:
            key = package_key(json.load(input_file))
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
            print("key=" + key, file=output)
        sys.exit(0)
    if sys.argv[1:] == ["--reusable-base"]:
        base = os.environ.get("BASE_SHA", "")
        if eligible_base(base):
            print(base)
        sys.exit(0)
    event = os.environ["GITHUB_EVENT_NAME"]
    ref = os.environ["GITHUB_REF"]
    paths = changes(os.environ.get("BEFORE", "")) if event == "push" and ref == "refs/heads/main" else None
    read_only, cleanup = cache_policy(event, ref, int(os.environ["GITHUB_RUN_NUMBER"]), paths)
    print(f"Gradle cache read-only={read_only}, cleanup={cleanup}")
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        print("read_only=" + str(read_only).lower(), file=output)
        print("cleanup=" + cleanup, file=output)
