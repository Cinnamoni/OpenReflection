# SPDX-License-Identifier: GPL-3.0-only
import unittest
from unittest.mock import patch
from version import next_version, remote_tags
from android_ci import cache_policy, dependency_input, eligible_base, reusable_paths, package_key

class AndroidCIPolicyTest(unittest.TestCase):
    def test_untrusted_read_only(self):
        self.assertEqual(cache_policy("pull_request", "refs/pull/1/merge", 10, None), (True, "never"))

    def test_periodic_and_release_maintenance(self):
        for event, number in [("push", 20), ("workflow_dispatch", 21)]:
            self.assertEqual(cache_policy(event, "refs/heads/main", number, []), (False, "on-success"))

    def test_main_changes(self):
        self.assertEqual(cache_policy("push", "refs/heads/main", 21, ["lib/main.dart"]), (True, "never"))
        self.assertEqual(cache_policy("push", "refs/heads/main", 21, ["android/gradle.properties"]), (False, "never"))
        self.assertEqual(cache_policy("push", "refs/heads/main", 21, None), (False, "never"))

    def test_remote_tags_version(self):
        with patch("version.subprocess.check_output", return_value="abcd\trefs/tags/v2.97\n1234\trefs/tags/v3.01\n5678\trefs/tags/other\n"):
            self.assertEqual(next_version(remote_tags()), ("3.02", 302))

    def test_package_key(self):
        data = {"generated": "2026-01-01", "packages": [{"name": "a", "rootUri": "file:///a-1"}]}
        self.assertEqual(package_key(data), package_key(dict(data, generated="2026-02-01")))
        self.assertNotEqual(package_key(data), package_key(dict(data, packages=[{"name": "a", "rootUri": "file:///a-2"}])))

    def test_reuse_allowlist(self):
        self.assertTrue(reusable_paths(["README.md", "docs/a.md", "tests/A.java",
                                        "test/foo_test.dart", "scripts/test-java.sh",
                                        "scripts/run_flutter_tests.py", "scripts/java_ci.py",
                                        "scripts/test_flutter_ci.py", "scripts/test_java_ci.py"]))
        for path in ("android/app/src/main/java/A.java", "lib/main.dart",
                     "assets/languages/en.json", "pubspec.yaml", ".github/workflows/release.yml",
                     "scripts/version.py", "scripts/android_ci.py", "LICENSE"):
            self.assertFalse(reusable_paths(["README.md", path]))
        self.assertFalse(reusable_paths(None))
        self.assertFalse(reusable_paths([]))

    def test_reuse_only_exact_base_parent(self):
        base = "a" * 40
        with patch("android_ci.subprocess.check_output", return_value=base + "\n"), patch(
                "android_ci.changes", return_value=["tests/A.java"]):
            self.assertTrue(eligible_base(base))
            self.assertFalse(eligible_base("b" * 40))
            self.assertFalse(eligible_base("untrusted-ref"))

    def test_dependency_paths(self):
        for path in ("pubspec.yaml", "android/app/build.gradle", ".github/workflows/release.yml",
                     "android/gradle/wrapper/gradle-wrapper.jar"):
            self.assertTrue(dependency_input(path))
        self.assertFalse(dependency_input("android/app/src/main/java/Example.java"))

if __name__ == "__main__":
    unittest.main()
