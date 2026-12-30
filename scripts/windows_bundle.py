# SPDX-License-Identifier: GPL-3.0-only
"""Shared Windows packaging checks. No Windows SDK required."""
import hashlib
import os
from pathlib import Path
import re
import shutil
import stat
import tempfile
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ARCHIVE = 'OpenReflection-Windows-x64.zip'
REQUIRED = (
    'OpenReflection.exe', 'flutter_windows.dll', 'data/icudtl.dat',
    'data/app.so', 'backend/openreflection-desktop.jar',
    'backend/json.jar', 'backend/runtime/bin/java.exe',
    'LICENSE', 'NOTICE.md', 'THIRD_PARTY.txt', 'Windows.md',
)


def validate_version(version, *, installer=False):
    pattern = r'[0-9]{1,5}\.[0-9]{2}' if installer else r'[0-9]{1,5}(?:\.[0-9]{1,5}){2}'
    if not re.fullmatch(pattern, version) or any(int(n) > 65535 for n in version.split('.')):
        raise SystemExit('Expected Windows version M.nn' if installer else 'Expected Windows version M.n.p')


def jdk_home():
    value = os.environ.get('JAVA_HOME')
    if not value:
        raise SystemExit('Set JAVA_HOME to the JDK 17 installation directory')
    home = Path(value).resolve()
    missing = [name for name in ('java.exe','javac.exe','jar.exe','jlink.exe')
               if not (home/'bin'/name).is_file()]
    if missing:
        raise SystemExit(f"Incomplete JDK at {home}. Missing {', '.join(missing)}")
    return home


def icon_command(root, icon):
    java = jdk_home()/'bin/java.exe' if os.name == 'nt' else 'java'
    return [str(java), '-Djava.awt.headless=true', str(root/'scripts/WindowsIcon.java'),
            str(root/'android/app/src/main/res'), str(icon)]


def check_entry(path):
    info = path.lstat()
    if stat.S_ISLNK(info.st_mode) or getattr(info, 'st_file_attributes', 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT:
        raise SystemExit(f'Unexpected link in Windows bundle: {path}')
    if not (stat.S_ISDIR(info.st_mode) or stat.S_ISREG(info.st_mode)):
        raise SystemExit(f'Unexpected file type: {path}')
    return info


def files_under(root):
    # Inspect each directory before descending, including junctions on Python 3.11.
    check_entry(root)
    for path in sorted(root.iterdir()):
        if stat.S_ISDIR(check_entry(path).st_mode):
            yield from files_under(path)
        else:
            yield path


def inventory(bundle):
    paths = list(files_under(bundle))
    for name in REQUIRED:
        path = bundle/name
        if path not in paths or not path.stat().st_size:
            raise SystemExit(f'Incomplete Windows bundle: {name}')
    if not any(bundle/'data/flutter_assets' in p.parents and p.stat().st_size for p in paths):
        raise SystemExit('Missing or empty Flutter assets')
    result = {}
    for path in paths:
        with path.open('rb') as stream:
            result[path.relative_to(bundle)] = hashlib.file_digest(stream, 'sha256').hexdigest()
    return result


def verify_archive(archive, expected):
    with ZipFile(archive) as zipped:
        names = zipped.namelist()
        if len(names) != len(expected) or set(names) != {p.as_posix() for p in expected}:
            raise SystemExit('Portable ZIP file list differs from the Windows bundle')
        for path, digest in expected.items():
            with zipped.open(path.as_posix()) as stream:
                if hashlib.file_digest(stream, 'sha256').hexdigest() != digest:
                    raise SystemExit(f'Portable ZIP content mismatch: {path}')


def write_archive(bundle, output):
    expected = inventory(bundle)
    with tempfile.TemporaryDirectory(dir=output.parent) as scratch:
        candidate = Path(scratch)/output.name
        with ZipFile(candidate, 'w') as zipped:
            for path in sorted(expected, key=lambda p: p.as_posix()):
                entry = ZipInfo(path.as_posix(), (1980,1,1,0,0,0))
                entry.compress_type = ZIP_DEFLATED
                entry.create_system = 0
                entry.external_attr = 0x20
                entry.file_size = (bundle/path).stat().st_size
                with (bundle/path).open('rb') as source, zipped.open(entry, 'w') as dest:
                    shutil.copyfileobj(source, dest, 1024*1024)
        verify_archive(candidate, expected)
        candidate.replace(output)
