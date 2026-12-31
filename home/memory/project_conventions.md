---
name: Project file conventions
description: Full spec for AI.md, IDEA.md, AGENTS.md, and related files; template system in climgr
type: user
---

## Project root (`{project_dir}`)

`{project_dir}` is resolved once at session start:
- Inside a git repo → `git rev-parse --show-toplevel` (the git root)
- Not a git repo → the directory Codex was launched from (`$PWD` at session start)

All relative file references (`AI.md`, `./src`, `./`) resolve from `$PWD`. Absolute paths (`/…`, `~…`) are taken as-is.

**Project instructions override global defaults:** the repository's `AGENTS.md`, substantive `CLAUDE.md`, and authoritative `AI.md`, `IDEA.md`, or `SPEC.md` govern the project as described in its instruction files. Codex reads `AGENTS.md` and the specified project documents; it does not treat `CLAUDE.md` as a replacement for Codex's instruction loader.

**Stay inside `{project_dir}`:** all writes and edits must target paths within `{project_dir}` unless the user explicitly names an external path. Never reach outside the project tree (e.g. `~/.codex/`, `/etc/`, another repo) on own initiative, even when a file there "should" be updated as a side effect of the task.

## Organization and user-level directories

An organization/user-level directory such as `~/Projects/<provider>/climgr/` or `~/Projects/<provider>/casapps/` is an umbrella for work across its child repositories. It must have its own `AI.md` describing the organization/user scope, what it contains, and the cross-repository work being done. Put that file in the organization/user directory as `AI.md`; if that directory has `.github/`, put it at `.github/AI.md` instead. These directories and their files are public by default: never put secrets, tokens, credentials, or other private data in an AI.md or other committed file.

Organization/user-level directories are never repositories. Never run Git or another VCS command with the organization/user directory as the working directory or repository target, including status and discovery commands. For cross-repository work, enter each child repository and run its VCS commands there; do not run VCS commands from the umbrella directory.

Do not use `git -C <child-repository>` to run commands from the umbrella directory. In child repositories, `git -C` is not a general-purpose bypass for the existing Git command restrictions: provider lookup is limited to the documented read-only `remote get-url origin` command; commits and normal pushes use `gitcommit`; raw push is limited to the exact named-branch deletion command; and `stash drop` is limited to one selected stash entry with explicit user authorization. Do not use other raw-push forms or broaden these exact exceptions.

This organization/user-level `AI.md` is separate from each child repository's project `AI.md`. Do not create or edit a child repository's `AI.md` just to satisfy the organization/user-level rule. For work in a child repository, reading the parent umbrella `AI.md` satisfies the spec guard's required-read marker; the hook does not require reading the child's `AI.md` or `SPEC.md`. Read child instructions when the task needs their project-specific details or the user directs it. This only changes the spec-read hook: all other instructions, test/lint and safety gates, VCS restrictions, and commit-message rules still apply. Existing child repositories may or may not have their own `AI.md`.

The organization/user-level file is maintained as the umbrella's own description and instructions, not copied from a Go, Rust, or Android application template. Its placement rule applies even if the umbrella directory is not itself a Git repository.

---

## File roles

| File | Role | Mutable during work? |
|------|------|----------------------|
| **AI.md** | THE HOW — implementation spec, readonly copy of the type template (go/, rust/, android/ or blood/) for application projects. Never modified after initial copy. Organization/user-level umbrella directories use the maintained description and instructions defined above instead; child repositories may also have their own project AI.md. Placeholders resolve from IDEA.md at runtime. When the template is updated in claudemgr, re-copy this file — no merge needed because it was never touched. | No for application template copies; yes for organization/user-level umbrella files |
| **SPEC.md** | Project-specific rule overrides — the only place where project rules may contradict the template or global conventions. Optional; create only when a project rule must differ or an IDEA.md feature needs a technical contract that AI.md does not define. An explicit SPEC.md override wins over AI.md within its stated scope; AI.md wins over global AGENTS.md. | Yes — only when adding or changing rule overrides |
| **IDEA.md** | THE WHAT — project intent, goal, and constraints only. Never the HOW. Three required sections (see below). Its non-goals only scope optional capabilities; they never relax AI.md baseline rules. | Yes |
| **TODO.AI.md** | AI-owned task list. Required when working on more than 2 items. Completed items are REMOVED in the commit that completes them (not marked done and left); rules: `gitcommit_conventions.md` § TODO.AI.md Completion. | Yes |
| **TODO.md** | Human-owned task list; AI **must** mark done when completed (leaving unmarked is misleading), never delete/empty entries | Limited |
| **PLAN.AI.md** | AI-owned implementation plan — delete when the work it describes is fully committed | Yes |
| **PROMPT.md** | Optional, human-owned prompt/instructions file at the project root. AI reads and follows it; never rewrites, deletes or restructures it (writing it needs explicit user approval) | No |
| **PLAN.md** | Human-owned plan; AI **must** mark done when completed, never delete entries or rewrite wholesale | Limited |
| **AGENTS.md** | Exact real-file copy of the short root `CLAUDE.md` loader, kept in sync and never a symlink | No |
| **CLAUDE.md** | Short loader pointing at AI.md and IDEA.md. No project-specific spec or rule content. Mirrored byte-for-byte into `AGENTS.md` (a real file copy, never a symlink), kept in sync. | No |

## Rule hierarchy (highest precedence first)

```
SPEC.md          ← project-specific rule overrides (wins over everything below)
AI.md            ← type template (wins over global)
Global config    ← ~/.codex/ (AGENTS.md, memory, settings, agents, skills, hooks), ~/.agents/ and the like; the fallback for work with no project spec
```

SPEC.md > AI.md > any global configuration. When files conflict, fix the lower-precedence file. `IDEA.md` never overrides any of them.

**Project specifications outrank global defaults where applicable, while current user instructions and platform safety controls remain in force:**
- **Conflict** — the specification wins (commit format, comment style, directory naming, build method, tool choice, output style, anything), with no question to the user and no blending of the two
- **Silence** — a global rule applies only where the specification says nothing about the subject
- **Never loosens** — a global file never relaxes a requirement of the specification or turns a required step into an optional one
- **Remembered preferences** — a preference from tool memory, a cache or an earlier session is a global rule and follows the same order
- **Not overridden** — current user instructions, system/developer instructions, Codex permission controls, and confirmation required before destructive actions
- **Reporting** — a global rule found to contradict the specification is not followed and the global file is never edited from a project session; say so to the user in one line

**If SPEC.md and AI.md conflict, SPEC.md wins — that is its purpose.**
**No SPEC.md (or an empty one): AI.md alone is the authority.** SPEC.md is never created just to log an AI.md defect.
**If AI.md and IDEA.md conflict, AI.md wins. Fix IDEA.md.** Never edit AI.md to match IDEA.md. If the product genuinely needs something AI.md forbids, STOP and ask the user — the answer is a SPEC.md rule override, and IDEA.md then states only the product-level behavior.

**The WHAT/HOW boundary is strict:**
- IDEA.md answers: what is this project, what must it do, what must it never do, what must it be compatible with
- AI.md answers: how to build it, how to structure the code, how to test it, which tools and patterns to use
- If content describes an implementation decision → it belongs in AI.md, not IDEA.md

### AI tool config files (Codex, Claude Code, Cursor, Windsurf, Aider, Copilot, Continue, etc.)

All AI tool configs follow the same split: **team config is committed; personal overrides, history, and cache are gitignored.** Codex uses `config.toml` and `.codex/config.toml`; Claude Code uses `.claude/settings.json` and `.claude/settings.local.json`. The same rule applies to every other tool. The full per-tool table — what to commit and what to ignore — is in `~/.codex/memory/gitignore_conventions.md`.

**New project detection:** if AI.md or IDEA.md is missing → new project. Plan first: create IDEA.md, copy the type template as AI.md, create the CLAUDE.md loader plus its AGENTS.md copy, write PLAN.AI.md and TODO.AI.md before touching code.

**Partial IDEA.md:** if IDEA.md exists but is missing one or more of the three required sections, do not proceed with work — add the missing sections first. Ask the user for the missing information rather than guessing. A partial IDEA.md is treated as absent for the section(s) it is missing.

## IDEA.md required layout (exactly three top-level sections, in this order)

```
## Project description
(Elevator pitch — who, what, why. Free-form prose. What the project IS, not how it works.)

## Project variables
(key: value pairs, lower_snake_case keys. Minimum required: project_name, project_org,
internal_name, internal_org. Add extras as needed: app_name (display name; use
project_name when absent), official_site, etc.)

## Business logic
(THE WHAT only — never the HOW. Valid content:
  - Features the project must have
  - Features it must NOT have
  - Compatibility requirements: "must be 100% compatible with X", "must interoperate with Y"
  - Feature parity requirements: "feature 1:1+ with Z" (at least as capable, can exceed)
  - Roles and user types that exist (not how auth is implemented)
  - Constraints and non-negotiables: "must work offline", "must run on single binary"
  - Trust boundaries: what is trusted, what is untrusted
  - Abuse cases and threat actors the project must defend against
  - `### Terminology` (only when the project has words of its own, or narrows a common word): a `Term` | `Meaning` | `Not` table; one concept, one term, used exactly in code, commands, config keys, UI text and docs; it never renames what AI.md names

Invalid in IDEA.md (belongs in AI.md):
  - Data models and schema definitions
  - API or page route implementation structure; the one exception is the source-contract inventory defined below
  - Implementation patterns or technology choices
  - Security implementation decisions (how to achieve a security property, not what it must be)
  - Anything describing HOW the project is built)
```

## Source-contract route inventories

Server projects record complete project-defined API contracts in `IDEA.md`'s `### API routes` table. Browser-facing projects also record project-defined pages and form actions in `### Page routes`. Each row names the method and path, authentication, purpose, and request/input and response/result summary. These inventories describe externally visible capabilities, not handler code, middleware, schema or route registration. Template-owned and compatibility routes may be mounted without appearing as project-defined routes. An incomplete TODO is not a route contract.

## Placeholder system

Placeholders in AI.md (e.g., `{project_name}`, `{PROJECT_ORG}`) are **reference tokens resolved at runtime from IDEA.md `## Project variables`**. AI.md itself stays read-only — placeholders are NOT substituted into the file at copy time.

| Placeholder | Mutability | On-disk use? |
|-------------|------------|--------------|
| `{project_name}` / `{PROJECT_NAME}` | Mutable (project may rename) | No |
| `{project_org}` / `{PROJECT_ORG}` | Mutable | No |
| `{internal_name}` / `{INTERNAL_NAME}` | **Stable** at first-time setup | Yes — config/data/cache dirs, systemd units |
| `{internal_org}` / `{INTERNAL_ORG}` | **Stable** at first-time setup | Yes — Bundle IDs, package IDs |
| `{maintainer_name}` / `{maintainer_email}` | Optional, from IDEA.md `## Project variables` | No — `{maintainer_name}` defaults to `{project_org}`; `{maintainer_email}` unset means every use omits the email part, nothing is invented |
| `{maintainer_label}` | Derived: `{maintainer_name} <{maintainer_email}>`, or the name alone | No |
| `{distribution_license}` | From IDEA.md; unset = `GPL-3.0-or-later` | No |
| `{plist_name}` | Derived, not stored: `io.github.{internal_org}.{internal_name}` | Yes |

**internal_name and internal_org are set once (initial value = project_name/project_org) and stay stable across ordinary renames. They reset only on an explicit user-directed org/repo rename (update IDEA.md, grep every consumer, migrate on-disk paths and units) or at a fork's first setup (reset to the fork's own `{project_name}`/`{project_org}`); a reset of a shipped project must migrate on-disk identifiers.**

## Template system

- There are Go, Rust, Android and Blood project templates. When starting a new project, copy the appropriate template as `AI.md`
- The copied `AI.md` is immediately read-only; project-specific values go in `IDEA.md`
- `SPEC.md` is not created at setup — only when a rule must differ or an IDEA.md feature needs a technical contract
- Template updates: re-copy the template over `AI.md` directly (no merge needed — `AI.md` was never modified)

## First-time setup flow

1. Check if IDEA.md exists with all required `## Project variables` entries
2. If not: detect values from directory structure (`basename "$PWD"`, `basename "$(dirname "$PWD")"`) — never guess
3. Confirm with user before writing
4. Create/update IDEA.md; set internal_name = project_name and internal_org = project_org (stable immediately)
5. If an existing CLAUDE.md or AGENTS.md has real project details, migrate them into IDEA.md; keep CLAUDE.md as a short loader only, and mirror the final root CLAUDE.md into AGENTS.md as an exact real-file copy

## Directory layout

```
{project_name}/
├── src/          # source code (Go, Rust, etc.)
├── app/          # source code (Android/Kotlin)
├── scripts/      # dev and install scripts (always committed)
├── tests/        # test runners and helpers (always committed)
├── deps/         # optional; committed, project-specific support files not
│                 # part of the build/release output itself (e.g. scripts or
│                 # Dockerfiles for building a dependency) — never a cache,
│                 # never temp/output; document its use in README/SPEC/IDEA
│                 # or the dir itself
├── docker/
│   ├── Dockerfile
│   ├── Dockerfile.dev
│   ├── docker-compose.yml
│   └── rootfs/   # files ADDed into image, mirroring Linux FHS
│       ├── etc/
│       └── usr/local/bin/   # entrypoint.sh, etc.
├── AI.md
├── IDEA.md
├── CLAUDE.md
├── AGENTS.md     # real-file copy of CLAUDE.md, never a symlink
└── ...
```

Temp, debug, test output and local build output: `${TMPDIR:-$HOME/.local/tmp}/{project_org}/{internal_name}/` (runs under `runs/{internal_name}-XXXXXX`, binaries under `{go,rust}/bin` and `release`) — never in the checkout, never committed. (`{internal_name}` is the stable on-disk identifier, never `{project_name}` which may change.)

## Task dependency ordering

When a task list has dependencies, execution order must respect them before sequence order.

**Rule:** resolve the dependency graph first; numbered/lettered order is a default tiebreaker only, not an execution mandate.

**Example:** tasks 1, 2, 3 and a, b, c where c→2 and a→2 (c and a must complete before 2):

```
Correct order: 1, a, c, 2, b, 3   (a and c unblock 2; 1 has no deps so runs first)
Wrong order:   1, 2, 3, a, b, c   (2 runs before its prerequisites)
```

**Rules:**
- Before starting any task list, scan for stated dependencies ("X before Y", "requires X", "needs X first")
- Build a mental dependency graph; topological-sort it; use label order only to break ties among tasks at the same depth
- If a dependency is ambiguous, ask before executing — never assume order
- Document the resolved order at the top of TODO.AI.md or PLAN.AI.md when the graph is non-trivial (3+ dependencies)
- A task is only "ready" when all its prerequisites are in a completed state

---

## Compliance schedule (per AI.md)

- Session start: read AI.md if starting a new project, returning after a long break, or after context compaction — otherwise load only what the current task requires
- Before each task: read only the parts of the spec directly relevant to what you are about to implement; do not pre-load the whole file speculatively
- Every 3–5 changes: verify the work against spec by reading only the sections that cover those changes
- Before task completion: check compliance against the relevant spec sections
- When uncertain about a spec requirement: read that specific section — never guess, never rely on memory of a prior session
- Spec files can change mid-session: note size and mtime (`stat -c '%s %Y'`) when reading AI.md, IDEA.md or SPEC.md; before each new request or TODO item, after any pull/merge/stash pop or compaction, and before a commit message, compare and run `git status --porcelain -- AI.md IDEA.md SPEC.md`; re-read only the changed sections

**Codex hook enforcement:** this repository's hook configuration and `home/AGENTS.md` define the active read-drift and spec-read gates. Their triggers, marker lifetime, and bypass mechanisms are Codex-specific; do not copy Claude Code hook names or bypass prefixes. Follow the installed Codex instructions and hooks.

## Language-specific implementation rules

For language-specific build rules, binary naming, Makefile targets, and code conventions see the dedicated files: `~/.codex/memory/go_conventions.md` and `~/.codex/memory/rust_conventions.md`.
