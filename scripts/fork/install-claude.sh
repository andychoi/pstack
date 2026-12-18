#!/usr/bin/env bash
# Install this repo's pstack skills and subagents for Claude Code.
#
#   skills/<name>/  -> ~/.agents/skills/<name>/   (the folder `npx skills add` uses)
#                      ~/.claude/skills/<name>    symlink to ../../.agents/skills/<name>
#   agents/*.md     -> ~/.claude/agents/*.md      (`npx skills add` never installs these)
#   docs/, README.md -> ~/.agents/                 (targets of the skills' ../../ links)
#
# Usage: scripts/fork/install-claude.sh [--dry-run] [--agents-only]
set -euo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
agents_home="$HOME/.agents/skills"
claude_skills="$HOME/.claude/skills"
claude_agents="$HOME/.claude/agents"

dry=0 agents_only=0
for a in "$@"; do
  case $a in
    --dry-run) dry=1 ;;
    --agents-only) agents_only=1 ;;
    -h|--help) sed -n 2,9p "$0"; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

run() { if ((dry)); then echo "would: $*"; else "$@"; fi; }

mkdir -p "$claude_agents"
for f in "$repo"/agents/*.md; do
  dest="$claude_agents/$(basename "$f")"
  # A Cursor model slug (model: claude-...-xhigh-fast) is not a Claude Code model value; drop it so
  # the agent takes the model the spawn passes (pstack-models.md), or the parent's.
  if ((dry)); then
    echo "would: install agent $(basename "$f") -> $dest"
  else
    awk 'NR==1 && /^---$/ {fm=1; print; next}
         fm && /^---$/ {fm=0}
         fm && /^model: *claude-/ {next}
         {print}' "$f" > "$dest"
    echo "agent  $(basename "$f" .md)"
  fi
done

((agents_only)) && exit 0

mkdir -p "$agents_home" "$claude_skills"
for d in "$repo"/skills/*/; do
  name=$(basename "$d")
  [[ -f $d/SKILL.md ]] || continue
  run rsync -a --delete "$d" "$agents_home/$name/"
  link="$claude_skills/$name"
  if [[ -L $link || ! -e $link ]]; then
    run ln -sfn "../../.agents/skills/$name" "$link"
  else
    echo "skip link: $link is a real folder, not a symlink (left as is)" >&2
  fi
done
((dry)) || echo "skills $(ls -d "$repo"/skills/*/ | wc -l | tr -d ' ') synced to $agents_home"

# Skills link to ../../docs/... and ../../README.md (poteto-help: guide pages, Claude Code adapter).
# From ~/.agents/skills/<name>/ those resolve to ~/.agents/docs and ~/.agents/README.md.
agents_root=$(dirname "$agents_home")
run rsync -a --delete "$repo/docs/" "$agents_root/docs/"
readme="$agents_root/README.md"
if [[ -e $readme ]] && ! grep -q 'pstack' "$readme"; then
  echo "skip: $readme exists and is not pstack's (left as is)" >&2
else
  run cp "$repo/README.md" "$readme"
fi
((dry)) || echo "docs   synced to $agents_root/docs, README.md to $readme"
echo "New agents appear in a running Claude Code session's agent list; restart if they do not."
