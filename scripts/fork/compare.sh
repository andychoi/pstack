#!/usr/bin/env bash
# Benchmark this fork against its sources and against what is installed.
#
#   1. backnotprop/pstack main (remote `upstream`): commits behind / ahead
#   2. cursor/plugins pstack/: version, and files Cursor ships that this fork lacks
#   3. installed copies: skills in ~/.agents/skills, agents in ~/.claude/agents that differ
#
# Usage: scripts/fork/compare.sh [--no-cursor]
set -euo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
cd "$repo"
check_cursor=1
[[ ${1:-} == --no-cursor ]] && check_cursor=0

echo "== backnotprop/pstack (upstream/main)"
git fetch -q upstream
behind=$(git rev-list --count HEAD..upstream/main)
ahead=$(git rev-list --count upstream/main..HEAD)
echo "behind $behind, ahead $ahead (fork-only commits)"
((behind)) && git log --oneline HEAD..upstream/main | sed 's/^/  /'

if ((check_cursor)); then
  echo "== cursor/plugins pstack/"
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  git clone -q --depth 1 --filter=blob:none --sparse https://github.com/cursor/plugins.git "$tmp/cp"
  git -C "$tmp/cp" sparse-checkout set pstack
  ver() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$1" 2>/dev/null || echo "?"; }
  echo "cursor $(ver "$tmp/cp/pstack/plugin.json") @ $(git -C "$tmp/cp" rev-parse --short HEAD); fork $(ver plugin.json)"
  missing=$(cd "$tmp/cp/pstack" && find . -type f | sed 's|^\./||' | sort | while read -r p; do [[ -e $repo/$p ]] || echo "$p"; done)
  if [[ -n $missing ]]; then echo "in cursor, not in fork:"; echo "$missing" | sed 's/^/  /'; else echo "no cursor file missing"; fi
fi

echo "== installed (Claude Code)"
stale=0
for d in skills/*/; do
  n=$(basename "$d")
  if [[ ! -d $HOME/.agents/skills/$n ]]; then echo "  skill not installed: $n"; stale=1
  elif ! diff -rq "$d" "$HOME/.agents/skills/$n" >/dev/null; then echo "  skill differs: $n"; stale=1; fi
done
for f in agents/*.md; do
  n=$(basename "$f")
  if [[ ! -f $HOME/.claude/agents/$n ]]; then echo "  agent not installed: $n"; stale=1
  elif ! diff -q <(grep -v '^model: *claude-' "$f") "$HOME/.claude/agents/$n" >/dev/null; then echo "  agent differs: $n"; stale=1; fi
done
if ! diff -rq docs "$HOME/.agents/docs" >/dev/null 2>&1; then echo "  docs differ or missing: ~/.agents/docs"; stale=1; fi
if ! cmp -s README.md "$HOME/.agents/README.md"; then echo "  README differs or missing: ~/.agents/README.md"; stale=1; fi
((stale)) && echo "run scripts/fork/install-claude.sh to sync" || echo "installed copies match"
