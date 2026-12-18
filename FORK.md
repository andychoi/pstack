# andychoi/pstack

A fork of [backnotprop/pstack](https://github.com/backnotprop/pstack), itself a mirror of
[cursor/plugins/pstack](https://github.com/cursor/plugins/tree/main/pstack). `main` is backnotprop's `main`
plus the fork-only files below; everything else is upstream's and stays byte-for-byte theirs.

## Why

`npx skills add backnotprop/pstack` installs `skills/` only. It never installs `agents/`, so Claude Code has
no `poteto-agent` and `poteto-mode` falls back to `general-purpose` delegates.

## Fork-only files

| Path | What |
|---|---|
| `FORK.md` | This file |
| `scripts/fork/install-claude.sh` | Installs skills to `~/.agents/skills` (with `~/.claude/skills` links) and agents to `~/.claude/agents`, dropping any Cursor `model:` slug. Also copies `docs/` and `README.md` to `~/.agents/`, so the skills' `../../docs/...` links (poteto-help's guide pages, the Claude Code adapter) resolve |
| `scripts/fork/compare.sh` | Benchmarks the fork: commits behind backnotprop, files Cursor ships that the fork lacks, installed copies that differ |

Keep fork edits in new files. Changing upstream files makes every sync a merge conflict; when a change to an
upstream file is unavoidable, list it here.

## Sync

```bash
scripts/fork/compare.sh            # what changed upstream, what is missing, what is stale locally
git fetch upstream && git merge upstream/main
git push origin main
scripts/fork/install-claude.sh     # update the installed copies
```

Remotes: `origin` = andychoi/pstack, `upstream` = backnotprop/pstack.
