#!/usr/bin/env python3
"""WorktreeCreate/WorktreeRemove hook: make Claude Code's worktrees with git-cow.

git-cow clones an extra checkout copy-on-write, so a worktree shares disk (and build
output) with it on APFS until files change. Same layout and branch name as Claude's
default: <repo>/.claude/worktrees/<name> on branch worktree-<name>.
"""
import json
import os
import subprocess
import sys


def git(*args: str, cwd: str) -> str:
    return subprocess.run(['git', *args], cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def create(payload: dict) -> None:
    common = git('rev-parse', '--path-format=absolute', '--git-common-dir', cwd=payload['cwd'])
    repo = os.path.dirname(common)
    path = os.path.join(repo, '.claude', 'worktrees', payload['name'])
    exclude = os.path.join(common, 'info', 'exclude')
    os.makedirs(os.path.dirname(exclude), exist_ok=True)
    with open(exclude, 'a+') as file:
        file.seek(0)
        if '/.claude/worktrees/' not in file.read().splitlines():
            file.write('/.claude/worktrees/\n')
    subprocess.run(['git', 'cow', 'add', '-b', f'worktree-{payload["name"]}', path], cwd=repo, check=True, stdout=sys.stderr)
    print(path)


def remove(payload: dict) -> None:
    path = payload['worktree_path']
    if os.path.isdir(path):
        subprocess.run(['git', 'cow', 'remove', '--force', path], cwd=path, check=True, stdout=sys.stderr)


def main() -> None:
    payload = json.load(sys.stdin)
    {'WorktreeCreate': create, 'WorktreeRemove': remove}[payload['hook_event_name']](payload)


if __name__ == '__main__':
    main()
