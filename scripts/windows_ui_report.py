# SPDX-License-Identifier: GPL-3.0-only
"""Summarise Windows UI tests and flag inline styling for review."""
from pathlib import Path
import re

RULES = {
    'colour': r'\b(?:Color\(0x[0-9a-fA-F]+|Colors\.\w+)',
    'dimension': r'\b(?:width|height|iconSize|radius)\s*:\s*\d+|\b(?:EdgeInsets(?:Directional)?|BorderRadius)\.\w+\(\d+',
    'type': r'\bfontSize\s*:\s*\d+',
}


def scan(source):
    hits = {name: [] for name in RULES}
    for number, line in enumerate(source.splitlines(), 1):
        code = line.partition('//')[0]
        for name, expr in RULES.items():
            if re.search(expr, code):
                hits[name].append(number)
    return hits


def report(results, slot):
    lines = ['### Windows UI quality']
    for name, counts in [('Passed', results.completed), ('Failed', results.failed),
                         ('Skipped', results.skipped)]:
        total = sum(n for (path, _), n in counts.items() if path.startswith('test/windows_'))
        lines.append(f'- {name} on this shard: {total}')
    for path in sorted(results.paths):
        if path.endswith('windows_workspace_snapshot_test.dart'):
            lines.append('- Workspace screenshot, spacing, clipping and overlap checks run on this shard.')
    if slot == 0:
        lines += ['', '#### Inline style review', '',
                  'Counts are source lines. Review deliberate palette, proof and geometry exceptions manually.',
                  '', '| Desktop file | Colour | Dimension | Type |', '|---|---:|---:|---:|']
        for path in sorted(Path('lib').glob('desktop_*.dart')):
            hits = scan(path.read_text(encoding='utf-8'))
            lines.append('| ' + path.name + ' | ' + ' | '.join(str(len(v)) for v in hits.values()) + ' |')
            for name, numbers in hits.items():
                if numbers:
                    print(f'UI review {name} {path} lines: {numbers}')
    return lines
