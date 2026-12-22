#!/usr/bin/env python3
"""One-time owner-requested maintenance: PATCH release bodies only.
The plan contains the previous body for every release for recovery/audit.
No releases are created/deleted, no tags, titles, assets or signing are changed.
"""
import json, os, time, urllib.request, urllib.error
from pathlib import Path

REPOSITORY = 'Cinnamoni/OpenReflection'
BRANCH = 'refs/heads/maintenance/refresh-release-notes-20261222'
if os.environ.get('GITHUB_REPOSITORY') != REPOSITORY or os.environ.get('GITHUB_REF') != BRANCH:
    raise SystemExit('This maintenance script only runs on its exact repository and branch.')
token = os.environ['GH_TOKEN']
plan = json.loads(Path('scripts/release-description-plan.json').read_text(encoding='utf-8'))
if plan['repository'] != REPOSITORY or len(plan['releases']) != 77:
    raise SystemExit('Unexpected plan')
records = plan['releases']
if len({r['id'] for r in records}) != len(records) or len({r['tag'] for r in records}) != len(records):
    raise SystemExit('Duplicate release')
def request(release_id, method='GET', body=None):
    if not isinstance(release_id, int) or release_id < 1:
        raise ValueError('Invalid release ID')
    # Only this fixed release-body endpoint is used.
    url = f'https://api.github.com/repos/{REPOSITORY}/releases/{release_id}'
    data = json.dumps({'body': body}, ensure_ascii=False).encode() if method == 'PATCH' else None
    req = urllib.request.Request(url, data=data, method=method, headers={
        'Authorization': 'Bearer '+token, 'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28', 'User-Agent': 'OpenReflection-release-notes-maintenance',
        'Content-Type': 'application/json',
    })
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=30) as response:
                return json.load(response)
        except urllib.error.HTTPError as exc:
            # Retry transient errors only. Never ignore conflicting data.
            if exc.code not in (429, 500, 502, 503, 504) or attempt == 2:
                raise RuntimeError(f'GitHub {method} release {release_id} returned {exc.code}') from None
            time.sleep(int(exc.headers.get('Retry-After','5')))
def verify(record, obj):
    if obj.get('id') != record['id'] or obj.get('tag_name') != record['tag']:
        raise RuntimeError(f"Release identity changed: {record['tag']}")
    if obj.get('body') not in (record['old_body'], record['new_body']):
        raise RuntimeError(f"Release body changed unexpectedly: {record['tag']}")
# Read every version before the first write. Respect any intervening edits.
pending=[]
for r in records:
    if not r['new_body'].startswith('## Highlights\n'):
        raise SystemExit('Invalid replacement')
    obj = request(r['id'])
    verify(r,obj)
    if obj['body'] != r['new_body']:
        pending.append(r)
print(f'Preflight passed: {len(records)} release bodies, {len(pending)} pending.', flush=True)
for r in pending:
    obj = request(r['id'])
    verify(r,obj)
    if obj['body'] != r['new_body']:
        updated = request(r['id'], 'PATCH', r['new_body'])
        if updated.get('id') != r['id'] or updated.get('tag_name') != r['tag'] or updated.get('body') != r['new_body']:
            raise RuntimeError(f"Release verification failed: {r['tag']}")
        print(f"Updated {r['tag']}", flush=True)
        time.sleep(1.1)
print(f'Confirmed {len(records)} descriptions; {len(pending)} updates this run.', flush=True)
