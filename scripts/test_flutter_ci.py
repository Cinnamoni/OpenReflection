# SPDX-License-Identifier: GPL-3.0-only
import unittest
from pathlib import Path
from run_flutter_tests import Results, partition, choose_shards, estimate_weight, slot_matrix


class FlutterCiTests(unittest.TestCase):
    def test_ui_review_flags_literal_styles_but_ignores_tokens_and_comments(self):
        from windows_ui_report import scan
        source = ('color:Color(0xff000000), width:32, fontSize:12\n'
                  'height:_WinSpace.command, // width:42\n'
                  'color:colors.onSurface, padding:EdgeInsets.all(8)')
        self.assertEqual(scan(source), {'colour': [1], 'dimension': [1, 3], 'type': [1]})


    def test_partition_is_complete_deterministic_and_includes_new_tests(self):
        files = ['test/help_test.dart', 'test/editor_test.dart', 'test/new_test.dart',
                 'test/home_refinement_test.dart', 'test/nested/newer_test.dart']
        first = partition(files, 3)
        self.assertEqual(first, partition(list(reversed(files)), 3))
        self.assertCountEqual([f for shard in first for f in shard], files)
        self.assertTrue(all(first))

    def test_expensive_parameterized_suites_start_early_on_separate_slots(self):
        heavy = ['test/help_projects_workflow_test.dart', 'test/help_localization_test.dart',
                 'test/help_windows_saved_photos_test.dart']
        paths = heavy + [f'test/extra_{i}_test.dart' for i in range(24)]
        weights = {p: estimate_weight(p, 'testWidgets("single declaration", body);') for p in paths}
        shards = partition(paths, 3, weights)
        self.assertCountEqual([s[0] for s in shards], heavy)
        self.assertCountEqual([p for s in shards for p in s], paths)
        self.assertGreater(estimate_weight(heavy[0], 'testWidgets(' * 120), weights[heavy[0]])

    def test_matrix_scales_to_a_thousand_tests(self):
        # 100 independent suites with 10 substantial widget tests apiece.
        source = ('testWidgets("example", (tester) async { await tester.pumpAndSettle(); });\n' * 10)
        weights = {f'test/future_{i}_test.dart': estimate_weight(f'test/future_{i}_test.dart', source)
                   for i in range(100)}
        count = choose_shards(weights)
        self.assertGreater(count, 3)
        self.assertLessEqual(count, 24)
        shards = partition(list(weights), count, weights)
        self.assertCountEqual([f for shard in shards for f in shard], list(weights))
        self.assertLessEqual(max(sum(weights[f] for f in shard) for shard in shards),
                             min(sum(weights[f] for f in shard) for shard in shards) + max(weights.values()))

    def test_reserved_slots_are_contiguous_and_capacity_is_respected(self):
        self.assertEqual(slot_matrix('[0,1,2]'), [0, 1, 2])
        for invalid in ['[]', '[0,2]', '[0,0]', '[false,1]', '["0",1]', '{}']:
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                slot_matrix(invalid)
        self.assertEqual(choose_shards({str(i): 10 for i in range(100)}, 16), 16)
        self.assertEqual(choose_shards({str(i): 10 for i in range(100)}, 24), 24)

    def test_invalid_partition(self):
        for files, count in [(['a', 'a'], 2), (['a'], 2), (['a'], 0)]:
            with self.subTest(files=files, count=count), self.assertRaises(ValueError):
                partition(files, count)

    def test_json_protocol_requires_every_regression_to_pass(self):
        path = 'test/a_test.dart'
        report = Results(Path.cwd(), [path])
        report.event({'type': 'suite', 'suite': {'id': 1, 'path': path}})
        for i, name in enumerate(['loading', 'original', 'future']):
            report.event({'type': 'testStart', 'time': 1,
                          'test': {'id': i, 'suiteID': 1, 'name': name}})
            report.event({'type': 'testDone', 'time': 5, 'testID': i,
                          'result': 'success', 'hidden': i == 0, 'skipped': False})
        report.event({'type': 'done', 'success': True})
        self.assertFalse(report.problems({path: ['original']}))
        self.assertTrue(report.problems({path: ['original', 'missing']}))
        self.assertEqual(sum(report.completed.values()), 2)

    def test_skipped_and_failed_regressions_cannot_pass(self):
        path = 'test/a_test.dart'
        for result, skipped in [('success', True), ('failure', False)]:
            report = Results(Path.cwd(), [path])
            report.event({'type': 'suite', 'suite': {'id': 1, 'path': path}})
            report.event({'type': 'testStart', 'time': 0,
                          'test': {'id': 2, 'suiteID': 1, 'name': 'original'}})
            report.event({'type': 'testDone', 'time': 5, 'testID': 2,
                          'result': result, 'hidden': False, 'skipped': skipped})
            report.event({'type': 'done', 'success': True})
            self.assertTrue(report.problems({path: ['original']}))


if __name__ == '__main__':
    unittest.main()
