# SPDX-License-Identifier: GPL-3.0-only
import unittest
from android_ci import cache_policy, dependency_input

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

    def test_dependency_paths(self):
        for path in ("pubspec.yaml", "android/app/build.gradle", ".github/workflows/release.yml",
                     "android/gradle/wrapper/gradle-wrapper.jar"):
            self.assertTrue(dependency_input(path))
        self.assertFalse(dependency_input("android/app/src/main/java/Example.java"))

if __name__ == "__main__":
    unittest.main()
