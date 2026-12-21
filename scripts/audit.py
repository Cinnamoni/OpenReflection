# SPDX-License-Identifier: GPL-3.0-only
"""Fail closed on changes to reviewed direct dependencies and unexpected payloads."""
import fnmatch
import hashlib
from pathlib import Path
import re
import subprocess
import tomllib

def require(ok, message):
    if not ok:
        raise SystemExit(message)

def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()

rules = tomllib.loads(Path('REUSE.toml').read_text())['annotations']
reviewed = {}
for row in Path('scripts/reviewed.sha256').read_text().splitlines():
    hashcode, name = row.split(maxsplit=1)
    require(digest(name) == hashcode, 'Review dependency or licence change in ' + name)
    reviewed[name] = hashcode

tracked = subprocess.check_output(['git','ls-files','-z']).decode().strip('\0').split('\0')
exceptions = {'LICENSE', 'THIRD_PARTY.txt', 'docs/Apache-2.0.txt', 'LICENSES/GPL-3.0-only.txt',
              'LICENSES/Apache-2.0.txt', 'android/gradle/wrapper/gradle-wrapper.jar'}
for name in tracked:
    p = Path(name)
    require(not p.is_symlink(), 'Review symbolic link ' + name)
    if name in exceptions:
        require(name in reviewed, 'Missing reviewed hash ' + name)
        continue
    ids = {r['SPDX-License-Identifier'] for r in rules if any(fnmatch.fnmatchcase(name, pat) for pat in r['path'])}
    require(len(ids) == 1 and ids <= {'GPL-3.0-only','Apache-2.0'}, 'Review licence for ' + name)
    # This one camera-derived project asset is explicitly reviewed and pinned.
    # Do not allow other bundled LUTs or general binary payloads.
    if name == 'android/app/src/main/resources/org/openreflection/handoff/skipper.bin':
        require(name in reviewed, 'Missing reviewed Skipper LUT hash')
        require(p.stat().st_size == 1048626, 'Invalid Skipper LUT size')
        continue
    if p.suffix in {'.gradle','.kts','.properties','.yaml','.lock'}:
        require(name in reviewed, 'Unreviewed dependency file ' + name)
    require(p.suffix in {'.java','.xml','.dart','.gradle','.sh','.py','.properties','.md','.yaml',
                         '.yml','.toml','.sha256','.bat'} or name in {'.gitignore','android/gradlew','docs/Gradle-NOTICE.txt'},
            'Unexpected asset ' + name)
    source = p.read_text()
    require('\0' not in source, 'Binary data ' + name)
    for header in re.findall(r'(?m)^\s*(?://|#) SPDX-License-Identifier: (\S+)', source):
        require(header in ids, 'Conflicting SPDX header ' + name)
    require(not re.search(r'-----BEGIN [A-Z ]*PRIVATE KEY-----|gh[pousr]_[a-zA-Z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,}|AKIA[A-Z0-9]{16}',source),
            'Possible credential in ' + name)
    if p.suffix in {'.java','.dart'}:
        # One reviewed, hash-pinned adapter reads only the installed default table.
        adapter = 'android/app/src/main/java/org/openreflection/handoff/InstalledFrame.java'
        updater = 'android/app/src/main/java/org/openreflection/handoff/ReleaseUpdater.java'
        require((name == adapter and name in reviewed) or
                (name == updater and name in reviewed and
                 not re.search(r'getResourcesForApplication|com\.feibi\.|createPackageContext',source)) or
                not re.search(r'getResourcesForApplication|com\.feibi\.|getPackageArchiveInfo|createPackageContext',source),
                'Review external application access in ' + name)
        require(not re.search(r'(?i)(?:password|api[_-]?key|token)\s*=\s*["\x27][^"\x27]{8,}',source),
                'Review literal credential in ' + name)
require(Path('LICENSE').read_bytes() == Path('LICENSES/GPL-3.0-only.txt').read_bytes(), 'GPL mismatch')
print('Reviewed dependency files, licence metadata and tracked files checked:',len(tracked))
