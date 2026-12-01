#!/usr/bin/env python3
"""Write the body of a GitHub release: the src/<mod>/changelog/vX.Y.Z.md files added or changed since a commit, one block per mod.

Usage: python tools/release_notes.py --since <sha> [--until HEAD] [--out file]
CI passes the commit of the previous release. GitHub adds its generated "Full Changelog" link below (generate_release_notes).
Prints nothing when no version file changed.
"""
import argparse, re, subprocess, sys

VERSION = re.compile(r'^src/([^/]+)/changelog/v(\d+(?:\.\d+)*)\.md$')

NOT_SHIPPED = {'sector-tools', 'item-effects', 'weapon-veils'}  # same rule as the release workflow's assembly step; folders ending in 'test' too


def git(*args):
    return subprocess.run(['git', *args], check=True, capture_output=True, text=True, encoding='utf-8').stdout


def build(since, until):
    out = git('diff', '--name-only', '--diff-filter=AM', since, until, '--', 'src')
    mods = {}
    for line in out.splitlines():
        m = VERSION.match(line.strip())
        if m and m.group(1) not in NOT_SHIPPED and not m.group(1).lower().endswith('test'):
            mods.setdefault(m.group(1), []).append((tuple(int(x) for x in m.group(2).split('.')), line.strip()))
    sections = []
    for mod in sorted(mods):
        for _, path in sorted(mods[mod], reverse=True):
            text = git('show', f'{until}:{path}').replace('\r\n', '\n').strip('\n')
            # Every version file starts with "## vX.Y.Z (date)"; name the mod in the heading.
            sections.append(re.sub(r'^## ', f'## {mod} ', text, count=1))
    return '\n\n'.join(sections) + '\n' if sections else ''


def main():
    a = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    a.add_argument('--since', required=True, help='commit of the previous release')
    a.add_argument('--until', default='HEAD')
    a.add_argument('--out', help='write to this file instead of stdout')
    o = a.parse_args()
    try:
        text = build(o.since, o.until)
    except subprocess.CalledProcessError as e:  # unknown commit (shallow clone, rewritten history): no notes beat a failed release
        print(f'release_notes: {e.stderr.strip()}', file=sys.stderr)
        text = ''
    if o.out:
        with open(o.out, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
    else:
        sys.stdout.write(text)


if __name__ == '__main__':
    main()
