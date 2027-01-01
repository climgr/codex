---
name: Drift prevention conventions
description: the pre-edit self-check checklist, post-compaction lazy re-verification, project_dir resolution from SessionStart/PostCompact context, and the /clear SessionStart-hook-bug workaround
type: user
---

# Drift Prevention Conventions

Drift = ignoring project-specific rules and reverting to global defaults or
prior-session assumptions.

## Self-Check Before Any Read or Write

1. Is this path inside `{project_dir}`?
2. Does this project have its own version of this file (AI.md, AGENTS.md,
   substantive CLAUDE.md, memory files)?
3. Am I applying a rule from THIS project's files, not a global assumption?
4. Is the working set still what the user defined — or have I quietly
   expanded it?

This self-check must be answered explicitly (in output or reasoning), not
silently assumed — skipping it is how stale global-default behavior sneaks
back in after a compaction.

## Post-Compaction Lazy Re-Verification

Do not bulk re-read AGENTS.md/CLAUDE.md/AI.md/SPEC.md after a compaction — that refills
context immediately and can trigger another compaction (`post-compact.sh`
deliberately does not inject the full files for this reason). Instead, treat
every rule as needing re-verification lazily: before each edit, search for
and read only the specific section of AGENTS.md/CLAUDE.md/AI.md/SPEC.md relevant to
that edit (`grep -n -- "^## "` or the file's own heading style to find it), the
same technique the `TODO.AI.md` PART-loading rule uses. Never assume a rule
from before the compaction still holds without checking its source section
first.

## Newest Spec Files

`AI.md`, `IDEA.md`, `SPEC.md`, `TODO.AI.md`, `TODO.md`, and `PLAN.AI.md` can
change while a session is open through user edits, a requested sync, a merge,
or another tool. The file on disk wins over anything read earlier or recalled
after compaction. Record a fingerprint when reading (`stat -c '%s %Y'` and,
when inside a Git repository, `git log -1 --format=%h -- <file>`). Compare it
with `git status --porcelain -- AI.md IDEA.md SPEC.md` before a new request,
before starting a PART or TODO item, after sync/checkout/merge/compaction, and
before writing a commit message. If a file is new, missing, changed, or was
never fingerprinted, inspect only its diff and affected sections, report the
change briefly, then continue. This is a status check, not a reason to reread
unchanged spec files.

The user never has to announce that a file changed. Run the check at the listed
moments; edits to `AI.md`, `IDEA.md`, or `SPEC.md` are detected from disk at the
next check. Do not answer from a stale copy or wait for the user to mention an
update.

## Organization/user umbrella AI.md and spec-read hooks

For a child repository directly under a non-repository organization/user
directory with `AI.md` or `.github/AI.md`, the parent umbrella `AI.md` is the
spec-guard's required read for edits in that child repository. The hook tracks
the umbrella file's fingerprint; a child repository's own `AI.md` or `SPEC.md`
does not need to be read just to satisfy the hook. Read child instructions when
the task depends on their project-specific details or the user directs it.
Read markers resolve the actual file path supplied by a file-read tool or
shown by a Bash read command, so the read still counts when that file is
outside the tool call's current directory.
The exception applies only to spec-read enforcement; other project rules,
VCS restrictions, test/lint and safety gates, and commit-message formatting
remain active. Hook markers are session-scoped because Codex may omit agent
identity from PreToolUse events; subagents still read the applicable spec as
required by the agent instructions. Compaction clears the marker, so the
umbrella file must be re-read.

These hooks resolve repository roots by checking `.git` paths and never run
VCS commands in a non-repository organization/user directory.

Agents the assistant launches work from current files, not a summary. Name the
applicable files and sections in the prompt, tell the agent to read them from
disk, and do not paraphrase the rules in place of the source. The agent checks
the current spec when it starts and again before reporting back.

## project_dir Resolution

If a SessionStart or PostCompact system message references a `project_dir`:
that path IS `{project_dir}` for this session.

## `/clear` Note

`SessionStart` hooks (including `session-start.sh`'s project_dir context
injection) are documented to fire on `/clear`, but in the current Codex
runtime they have not fired reliably. This isn't a gap in practice:
`{project_dir}` is already
self-derived from `git rev-parse --show-toplevel`, falling back to `$PWD`
when not in a git repo, not from the hook's injected text — so re-run the
Session Start sync sequence yourself after any `/clear` using that same
resolution; don't wait for hook-injected context that won't arrive.
