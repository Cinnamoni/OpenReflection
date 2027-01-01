# SPDX-License-Identifier: GPL-3.0-only
"""Release-mode checks on the disposable CI emulator, using Android's own UI hierarchy."""
import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

PACKAGE = 'org.openreflection.hybrid'
HOST = PACKAGE + '/org.openreflection.handoff.'
FIXTURE = Path('test/fixtures/android/lake.jpg')


def adb(*args, data=None):
    return subprocess.run(['adb', '-e', *args], input=data, stdout=subprocess.PIPE,
                          timeout=90, check=True).stdout.decode(errors='replace').strip()


def shell(*args):
    return adb('shell', *args)


def hierarchy():
    # Flutter exposes its virtual accessibility tree after an accessibility client attaches.
    result = shell('uiautomator', 'dump', '/data/local/tmp/reflection.xml')
    if 'dumped' not in result.lower():
        return []
    root = ET.fromstring(shell('cat', '/data/local/tmp/reflection.xml'))
    return [(n.get('text', '') + '\n' + n.get('content-desc', ''), n.get('bounds', ''))
            for n in root.iter('node') if n.get('package') == PACKAGE]


def find(label, tap=False, timeout=60):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        rows = hierarchy()
        for text, box in rows:
            if label in ('Skip','Auto','Apply','Continue') and label not in text.splitlines():
                continue
            if label not in text or ('Switch to ' in text and not label.startswith('Switch to ')):
                continue
            if tap:
                x, y, right, bottom = map(int, re.findall(r'-?\d+', box))
                shell('input', 'tap', str((x + right)//2), str((y + bottom)//2))
            print('Verified', label, flush=True)
            return
        time.sleep(.5)
    raise AssertionError((label, [text for text, _ in rows]))


def launch():
    out = shell('am', 'start', '-W', '-S', '-n', HOST + 'FlutterHome')
    print(out, flush=True)
    return int(re.search(r'TotalTime:\s*(\d+)', out)[1])


def verify_assets(apk):
    folder = Path('android/app/src/main/resources')
    with zipfile.ZipFile(apk) as archive:
        for path in folder.rglob('*'):
            if path.is_file() and (path.name.endswith('.bin') or path.name.endswith('.bin.gz')):
                if archive.read(path.relative_to(folder).as_posix()) != path.read_bytes():
                    raise AssertionError('Packaged table changed: ' + path.name)


def import_shared():
    collection = 'content://media/external/images/media'
    shell('content', 'insert', '--uri', collection, '--bind', '_display_name:s:reflectioncheck.jpg',
          '--bind', 'mime_type:s:image/jpeg')
    ids = shell('content', 'query', '--uri', collection, '--projection', '_id:_display_name')
    photo = re.search(r'_id=(\d+), _display_name=reflectioncheck.jpg', ids)[1]
    uri = collection + '/' + photo
    adb('shell', 'content', 'write', '--uri', uri, data=FIXTURE.read_bytes())
    shell('am', 'start', '-W', '-n', HOST + 'ShareImport', '-a', 'android.intent.action.SEND',
          '-d', uri, '-t', 'image/jpeg', '--grant-read-uri-permission',
          '--eu', 'android.intent.extra.STREAM', uri)
    find('Done')
    find('Auto')
    shell('input', 'keyevent', 'KEYCODE_HOME')
    time.sleep(2)


def run(ordinary, optimized):
    if '1' not in [shell('getprop', key) for key in ('ro.kernel.qemu', 'ro.boot.qemu')]:
        raise RuntimeError('Disposable emulator required')
    rows = []
    shell('logcat', '-c')
    for index, apk in enumerate([ordinary, optimized]):
        verify_assets(apk)
        print(adb('install', '-r', apk), flush=True)
        launch()
        if index == 0:
            find('Skipper · 13.3', tap=True)
            find('Continue', tap=True)
            find('Skip', tap=True)
            find('Choose photo')
            import_shared()
        else:
            # A reinstall without -r or a preferences reset would show the tour again.
            find('Continue editing', tap=True)
            find('Done')
            find('Quick Edit', tap=True)
            find('Switch to Pro Edit', tap=True)
            find('Pro Edit', tap=True)
            find('Switch to Quick Edit', tap=True)
            find('Quick Edit')
            find('Auto', tap=True)
            find('Compare any two', tap=True, timeout=240)
            find('Use A', timeout=120)
            shell('input', 'keyevent', 'KEYCODE_BACK')
            find('Apply', tap=True)
            find('Done')
            launch()
            find('Choose photo')
            find('Manage library', tap=True)
            find('Library')
            shell('input', 'keyevent', 'KEYCODE_BACK')
            find('Choose photo')
            shell('settings', 'put', 'system', 'font_scale', '2.0')
            find('Choose photo')
            shell('settings', 'put', 'system', 'font_scale', '1.0')
        samples = []
        for _ in range(3):
            samples.append(launch())
            find('Choose photo')
        rows.append((Path(apk).stat().st_size, sorted(samples)[1]))
    errors = shell('logcat', '-d', '-b', 'crash')
    if PACKAGE in errors:
        raise AssertionError(errors[-3000:])
    report = ['## Android x64 emulator release comparison',
              '| Variant | APK bytes | Median cold Activity start (ms) |',
              '|---|---:|---:|']
    for label, (size, ms) in zip(['Standard', 'R8 + resource shrinking'], rows):
        report.append(f'| {label} | {size} | {ms} |')
    report.append('Three cold starts each. Activity timing excludes the wait for usable Flutter controls.')
    print('\n'.join(report))
    with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as out:
        print('\n'.join(report), file=out)


if __name__ == '__main__':
    run(*sys.argv[1:])
