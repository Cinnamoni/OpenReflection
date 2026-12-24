# SPDX-License-Identifier: GPL-3.0-only
"""Fail closed on changes to reviewed direct dependencies and unexpected payloads."""
import fnmatch
import hashlib
import json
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

# JSON is allowed only for reviewed, text-only language-pack assets. Other
# JSON payloads remain forbidden, as do binary data and possible credentials.
language_path = re.compile(r'assets/languages/([a-z]{2,3}(?:-[A-Za-z]{2,4})?)\.json')
def unique_pairs(pairs):
    out = {}
    for key, value in pairs:
        require(key not in out, 'Duplicate language key ' + key)
        out[key] = value
    return out

def validate_language(name, source, code):
    require(len(source.encode('utf-8')) <= 1024 * 1024, 'Language pack too large ' + name)
    pack = json.loads(source, object_pairs_hook=unique_pairs)
    require(isinstance(pack, dict) and set(pack) == {'code', 'name', 'rtl', 'strings'}, 'Invalid language schema ' + name)
    require(pack['code'] == code and isinstance(pack['name'], str) and bool(pack['name'].strip())
            and isinstance(pack['rtl'], bool) and isinstance(pack['strings'], dict), 'Invalid language metadata ' + name)
    for key, value in pack['strings'].items():
        require(isinstance(key, str) and bool(key.strip()) and isinstance(value, str) and bool(value.strip()),
                'Invalid translated string in ' + name)
        placeholders = r'\{[A-Za-z][A-Za-z0-9_]*\}'
        require(sorted(re.findall(placeholders, key)) == sorted(re.findall(placeholders, value)),
                'Changed placeholders in ' + name + ': ' + key)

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
    if name in {'android/app/src/main/resources/org/openreflection/handoff/ideal.bin',
                'android/app/src/main/resources/org/openreflection/handoff/refined.bin'}:
        require(name in reviewed and p.stat().st_size == 1048626, 'Invalid experimental LUT '+name)
        continue
    # The original camera-derived project asset is explicitly reviewed and pinned.
    # Do not allow other bundled LUTs or general binary payloads.
    if name == 'android/app/src/main/resources/org/openreflection/handoff/skipper.bin':
        require(name in reviewed, 'Missing reviewed Skipper LUT hash')
        require(p.stat().st_size == 1048626, 'Invalid Skipper LUT size')
        continue
    if p.suffix in {'.gradle','.kts','.properties','.yaml','.lock'}:
        require(name in reviewed, 'Unreviewed dependency file ' + name)
    language = language_path.fullmatch(name)
    require(p.suffix in {'.java','.xml','.dart','.gradle','.sh','.py','.properties','.md','.yaml',
                         '.yml','.toml','.sha256','.bat'} or name in {'.gitignore','android/gradlew','docs/Gradle-NOTICE.txt'} or language is not None,
            'Unexpected asset ' + name)
    source = p.read_text()
    require('\0' not in source, 'Binary data ' + name)
    if language is not None:
        validate_language(name, source, language.group(1))
    for header in re.findall(r'(?m)^\s*(?://|#) SPDX-License-Identifier: (\S+)', source):
        require(header in ids, 'Conflicting SPDX header ' + name)
    require(not re.search(r'-----BEGIN [A-Z ]*PRIVATE KEY-----|gh[pousr]_[a-zA-Z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,}|AKIA[A-Z0-9]{16}',source),
            'Possible credential in ' + name)
    if p.suffix in {'.java','.dart'}:
        require(not re.search(r'getResourcesForApplication|com\.feibi\.|createPackageContext',source),
                'Review external application access in ' + name)
        require(name.endswith('/ReleaseUpdater.java') or not re.search(r'getPackageArchiveInfo',source),
                'Review external application archive access in ' + name)
        require(not re.search(r'(?i)(?:password|api[_-]?key|token)\s*=\s*["\x27][^"\x27]{8,}',source),
                'Review literal credential in ' + name)
require(Path('LICENSE').read_bytes() == Path('LICENSES/GPL-3.0-only.txt').read_bytes(), 'GPL mismatch')
print('Reviewed dependency files, licence metadata and tracked files checked:',len(tracked))
