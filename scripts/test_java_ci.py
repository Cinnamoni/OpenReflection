# SPDX-License-Identifier: GPL-3.0-only
import tempfile
import unittest
from pathlib import Path

from java_ci import (cache_valid, choose_shards, class_manifest, estimated_tasks,
                     partition, required_tasks, slot_matrix, verify_tasks, write_cache)


class JavaCiTest(unittest.TestCase):
    def test_original_tasks_and_new_tests_are_required(self):
        original = sorted(required_tasks())
        verify_tasks([tuple(name.split('.')) for name in original] + [('FutureCheck',)])
        with self.assertRaises(ValueError):
            verify_tasks([tuple(name.split('.')) for name in original[1:]])
        with self.assertRaises(ValueError):
            verify_tasks([tuple(name.split('.')) for name in original + original[:1]])

    def test_1000_tests_partition_deterministically(self):
        tasks = [(f'Test{i:04d}',) for i in range(1000)]
        cost = lambda t: 1 + int(t[0][4:]) % 11
        count = choose_shards([cost(t) for t in tasks], 24)
        self.assertGreater(count, 4)
        self.assertLessEqual(count, 24)
        shards, loads = partition(tasks, count, cost)
        self.assertEqual((shards, loads), partition(list(reversed(tasks)), count, cost))
        self.assertCountEqual([t for shard in shards for t in shard], tasks)
        self.assertLessEqual(max(loads) - min(loads), 11)

    def test_slots_must_cover_contiguous_indices(self):
        self.assertEqual(slot_matrix('[0,1,2,3]'), [0,1,2,3])
        for invalid in ('[]', '[0,2]', '[0,0]', '[false,1]', '["0"]'):
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                slot_matrix(invalid)
        self.assertEqual(choose_shards([100] * 1000, 16), 16)

    def test_cache_exact_key_and_full_class_inventory(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            classes = directory / 'classes'
            classes.mkdir()
            a = classes / 'A.class'
            a.write_bytes(b'a')
            write_cache(directory, 'exact-key')
            self.assertTrue(cache_valid(directory, 'exact-key'))
            self.assertFalse(cache_valid(directory, 'different-compiler-or-source'))
            a.write_bytes(b'changed')
            self.assertFalse(cache_valid(directory, 'exact-key'))
            a.write_bytes(b'a')
            (classes / 'B.class').write_bytes(b'b')
            self.assertFalse(cache_valid(directory, 'exact-key'))
            (classes / 'B.class').unlink()
            a.unlink()
            self.assertFalse(cache_valid(directory, 'exact-key'))

    def test_future_check_discovery_estimate(self):
        entries = {name.split('.')[0] for name in required_tasks()}
        files = [f'tests/{name}.java' for name in entries] + ['tests/FutureCheck.java']
        self.assertIn('FutureCheck', estimated_tasks(files))
        self.assertEqual(set(estimated_tasks(files)), required_tasks() | {'FutureCheck'})


if __name__ == '__main__':
    unittest.main()
