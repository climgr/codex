---
name: .gitignore conventions
description: Format, structure, and standard entries for .gitignore files in CasjaysDev projects
type: user
---

## Format

**Header line** (first line):
```
# gitignore created on MM/DD/YY at HH:MM
```

**Second line** — always present, suppresses dir-message prompt in some git tools:
```
ignoredirmessage
```

Sections are separated by a blank line and a `# comment` describing the group.

## Standard Entries

Every project `.gitignore` includes these:

```gitignore
# gitignore created on MM/DD/YY at HH:MM
ignoredirmessage

# ignore commit message
**/.gitcommit

# ignore build failure markers
**/.build_failed*

# ignore backup files
**/*.bak

# ignore push/git control files
**/.no_push
**/.no_git

# ignore install markers
**/.installed

# ignore work in progress scripts
**/*.rewrite.sh
**/*.refactor.sh

# ignore dotenv files
.env
app.env
default.env

# ignore log and temp files
*.log
*.tmp
*.temp

# OS generated files
### Linux ###
*~
.fuse_hidden*
.directory
.Trash-*
.nfs*

### macOS ###
.DS_Store?
.AppleDouble
.LSOverride
._*
.DocumentRevisions-V100
.fseventsd
.Spotlight-V100
.TemporaryItems
.Trashes
.VolumeIcon.icns
.com.apple.timemachine.donotpresent
.AppleDB
.AppleDesktop
Network Trash Folder
Temporary Items
.apdisk
*.icloud

### Windows ###
Thumbs.db
Thumbs.db:encryptable
ehthumbs.db
ehthumbs_vista.db
*.stackdump
[Dd]esktop.ini
$RECYCLE.BIN/
*.cab
*.msi
*.msix
*.msm
*.msp
*.lnk
```

## Project-Type Additions

Add these for projects that use them:

```gitignore
# Docker Compose local override (auto-loaded by `docker compose`, may contain sensitive data)
docker-compose.override.yml

# rootfs build directory
rootfs

# Go build output
binaries/
releases/

# Rust build output
target/
binaries/
releases/

# Legacy CI scratch directory; never create or commit
.ci-tmp/

# IDE and editor files
.idea/
.vscode/
*.swp
*.swo

# Runtime volume data — NEVER commit (see compose rules below)
volumes/
docker/volumes/

# AI tool — Codex (personal/secret only)
AGENTS.override.md
.codex/config.toml
# Codex runtime files — session data, edit history, backups, cache
.codex/backups/
.codex/cache/
.codex/file-history/
.codex/history.jsonl
.codex/.credentials.json
.codex/projects/
.codex/statsFile
.codex/*.lock

# AI tool — Claude Code (legacy project config; ignore personal/runtime data only)
.claude/settings.local.json
CLAUDE.local.md
# Claude Code runtime files — session data, edit history, backups, cache
.claude/backups/
.claude/cache/
.claude/file-history/
.claude/history.jsonl
.claude/.credentials.json
.claude/projects/
.claude/statsFile
.claude/*.lock

# AI tool — Cursor (personal/secret only)
.cursor/settings.json

# AI tool — Windsurf (personal/secret only)
.windsurf/settings.json

# AI tool — Aider (history and cache; conf and ignore are committed)
.aider.chat.history.md
.aider.input.history
.aider.llm.history
.aider.tags.cache.v3/

# AI tool — Continue (personal data; config.json is committed)
.continue/dev_data/
.continue/session.json
.continue/index/

# AI tool — Codeium / Windsurf cache
.codeium/

# AI tool — Cline / Roo (cache only; rules files are committed)
.cline/cache/

# AI tool — generic catch-all for personal/secret AI directories
.ai/
```

## AI tool config — committed vs gitignored

The same logic applies to every AI tool: **team config is committed; personal overrides and credentials/cache are gitignored.** For Codex, keep project instructions and shared agents/skills/hooks in the repository; put personal settings in the user-level `~/.codex/config.toml`.

| Tool | Committed (team config) | Gitignored (personal / cache / secret) |
|------|------------------------|----------------------------------------|
| Codex | `AGENTS.md`, `.codex/agents/`, `.codex/skills/`, `.codex/hooks/` when shared by the team | `AGENTS.override.md` and personal config/credentials stay local or in `~/.codex/` |
| Claude Code (legacy) | `.claude/settings.json`, `.claude/CLAUDE.md`, `.claude/commands/`, `.claude/agents/`, `.claude/hooks/`, `.claude/plans/` | `.claude/settings.local.json`, `CLAUDE.local.md`, and `.claude` runtime data |
| Cursor | `.cursor/rules/`, `.cursor/mcp.json`, `.cursorignore`, `.cursorrules` (legacy) | `.cursor/settings.json` |
| Windsurf | `.windsurf/rules/`, `.windsurfrules`, `.codeiumignore` | `.windsurf/settings.json` |
| Aider | `.aider.conf.yml`, `.aiderignore` | `.aider.chat.history.md`, `.aider.input.history`, `.aider.llm.history`, `.aider.tags.cache.v3/` |
| GitHub Copilot | `.github/copilot-instructions.md` | (no personal files in repo) |
| Continue | `.continue/config.json`, `.continue/prompts/` | `.continue/dev_data/`, `.continue/session.json`, `.continue/index/` |
| Codeium | `.codeiumignore` | `.codeium/` |
| Cline / Roo | `.clinerules`, `.roomodes` | `.cline/cache/` |

**Rule:** never gitignore a tool's entire directory — pinpoint only the personal/secret/cache files. Blanket-ignoring `.claude/`, `.codex/`, `.cursor/`, or `.windsurf/` would also ignore the rules/team config that should be committed.

**Codex rule:** `AGENTS.md` and any project-scoped `.codex/agents/`, `.codex/skills/`, or `.codex/hooks/` are committed when they are team policy. `AGENTS.override.md` is for local instructions and must be gitignored; user-level configuration and secrets do not belong in the repository.

**Docker Compose and `.dockerignore` rules** are in `~/.codex/memory/dockerfile_conventions.md`.

## Language-specific additions

Add these for projects that use them:

```gitignore
# Python
__pycache__/
*.py[cod]
*.pyo
*.pyd
.venv/
venv/
env/
dist/
build/
*.egg-info/
.eggs/
*.egg

# Node.js / JavaScript / TypeScript
node_modules/
.npm/
dist/
.cache/
*.tsbuildinfo
```

## What is NOT ignored

- `.env.example`, `.env.sample`, `app.env.example`, `app.env.sample`, `default.env.example`, `default.env.sample` — committed; they are safe templates
- `.github/trufflehog-exclude.txt` may exclude `.env.example`, `.env.sample`, and fixture directories because they intentionally contain placeholder secrets.
- `!*/README*` — README files are always kept
- Legacy Claude team config — `.claude/settings.json`, `.claude/CLAUDE.md`, `.claude/plans/`, `.claude/commands/`, `.claude/agents/`, `.claude/hooks/` — committed; personal settings and runtime files listed above are ignored
- `AGENTS.md`, `.codex/agents/`, `.codex/skills/`, `.codex/hooks/` — commit only when intended as shared project policy
- AI tool team rules — `.cursor/rules/`, `.cursorignore`, `.cursorrules`, `.windsurf/rules/`, `.windsurfrules`, `.codeiumignore`, `.aider.conf.yml`, `.aiderignore`, `.github/copilot-instructions.md`, `.continue/config.json`, `.clinerules`, `.roomodes` — committed
