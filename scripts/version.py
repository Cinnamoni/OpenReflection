# SPDX-License-Identifier: GPL-3.0-only
"""Advance the highest published vM.nn tag without counting failed workflow runs."""
import argparse
import os
import re
import subprocess

def next_version(tags):
    codes = [199]  # Start the 2.x line at 2.00 until v2.00 is tagged.
    for tag in tags:
        match = re.fullmatch(r'v([1-9][0-9]*)\.([0-9]{2})',tag)
        if match:
            codes.append(100*int(match[1])+int(match[2]))
    code=max(codes)+1
    if code>2100000000:
        raise ValueError("Android version code out of range")
    return f'{code//100}.{code%100:02d}',code

def remote_tags():
    # Query refs directly. Shallow checkouts can omit release tags even with
    # fetch-tags enabled. Do not fetch tag history just to calculate a version.
    output = subprocess.check_output(['git', 'ls-remote', '--refs', '--tags', 'origin'], text=True)
    return [line.split('\t', 1)[1].removeprefix('refs/tags/')
            for line in output.splitlines() if '\trefs/tags/' in line]

if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--remote-tags', action='store_true')
    args = parser.parse_args()
    tags=remote_tags() if args.remote_tags else subprocess.check_output(['git','tag','--list'],text=True).splitlines()
    name,code=next_version(tags)
    with open(os.environ['GITHUB_OUTPUT'],'a') as stream:
        print('name='+name,file=stream)
        print('code='+str(code),file=stream)
