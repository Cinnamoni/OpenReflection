#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Measure Java reply encoding/allocation, with exact existing wire parity."""
import argparse
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--iterations', type=int, default=40)
    args = parser.parse_args()
    if args.iterations < 10:
        parser.error('Use at least ten timed pairs')
    subprocess.run([sys.executable, str(ROOT / 'scripts/build_desktop.py')], check=True)
    home = Path(os.environ.get('JAVA_HOME', ''))
    suffix = '.exe' if os.name == 'nt' else ''
    java = home / 'bin' / ('java' + suffix)
    if not java.is_file():
        java = 'java'
    output = ROOT / 'build/preview-reply-benchmark'
    output.mkdir(parents=True, exist_ok=True)
    backend = ROOT / 'build/desktop'
    cp = os.pathsep.join(map(str, [backend / 'openreflection-desktop.jar', backend / 'json.jar']))
    subprocess.run([str(java), '-m', 'jdk.compiler/com.sun.tools.javac.Main', '-source', '17', '-target', '17',
                    '-cp', cp, '-d', str(output), str(ROOT / 'scripts/benchmarks/PreviewReply.java')], check=True)
    subprocess.run([str(java), '-Xms128m', '-Xmx768m', '-Djava.awt.headless=true', '-cp',
                    str(output) + os.pathsep + cp, 'org.openreflection.handoff.PreviewReply', str(args.iterations)], check=True)


if __name__ == '__main__':
    main()
