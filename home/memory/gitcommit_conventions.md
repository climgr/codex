---
name: gitcommit conventions
description: gitcommit invocation rules, COMMIT_MESS message format, emoji map, cadence, push behavior, and the pre-commit test/lint gate sequence
type: user
---

Never hardcode the path to `gitcommit` (e.g., `/usr/local/bin/gitcommit`).

**Why:** The binary may live in `~/.local/bin`, `/usr/bin`, or elsewhere depending on the machine. It's always in PATH, so just reference it as `gitcommit`.

**How to apply:** In `{project_dir}/AGENTS.md`, substantive legacy `{project_dir}/CLAUDE.md`, documentation, or any instruction that references the gitcommit wrapper, write `gitcommit` without a path prefix.

---

**`gitcommit` creates the remote repo automatically.** If the GitHub remote does not exist, `gitcommit` creates it and sets the upstream — no manual `gh repo create` or `git remote set-url` step is needed before or after.

---

**Never read the `gitcommit` script itself.** It is a pre-approved, trusted command — invoke it as documented; never inspect the script file before use. Reading it is a speculative read violation. The invocation contract is fully specified in the Commit Workflow section of `~/.codex/AGENTS.md`; the script internals are irrelevant.

---

**Never use bare `@` in a commit message body.** Any `@username` in a commit message body creates a GitHub contributor notification and links the handle — even if the intent is just to reference a name. Only use `@username` when intentionally crediting a real contributor. Otherwise write the name without `@`, or wrap it in backticks to prevent GitHub from parsing it as a mention.

---

## Message Format

`{emoji} {Verb} {specific subject} {emoji}` (≤64 characters including emoji;
use an imperative verb such as Add, Fix, Remove, Rename, Replace, or Split) +
blank line + a first paragraph explaining why + `- path: change` bullets per
file.

Emoji map: ✨ feat · 🐛 fix · 📝 docs · 🎨 style · ♻️ refactor · ⚡ perf · ✅ test · 🔧 chore · 🔒 security · 🗑️ remove · 🚀 deploy · 📦 deps

A title must name the actual change and pass the `git log --oneline` test: a
reader who has not seen the TODO list, conversation, or diff can understand what
changed. Never use a status or bookkeeping title such as `done`, `fixes`,
`updates`, `misc`, `wip`, `sync`, a count of completed items, or a title about
the TODO file. The final TODO item is titled for the work it completes.

Write `{dir}/.git/COMMIT_MESS` from `git status --porcelain` + `git diff --stat` output — every changed or untracked file described; never write from memory. Re-read `COMMIT_MESS` and compare against the diff before committing — rewrite if anything is missing or wrong. Mechanically enforced by `enforce-commit-mess-coverage.sh`: `gitcommit --dir {dir} all` is blocked while any changed/untracked file in the tree lacks a `- path: change` bullet (a `- dir/: ...` bullet covers files beneath it) — especially relevant after long-running tasks, where the tree accumulates far more files than recent context remembers.

`gitcommit --dir {dir} spec` commits only Markdown spec files. Replace `{dir}` with a literal absolute path in each command. Shell variables such as `"$d"`, command substitutions, and unexpanded placeholders are rejected by the command-shape hook; issue one `gitcommit` command per project instead of looping over a variable. Never pass `-m` or `--message`; write the message in `COMMIT_MESS`.

**Never invent a third-party role label** (`operator decision`, `owner decision`, `admin approved`, etc.) to describe who made a change. Codex runs as the user's own agent, not a separate operator/service — there is no third party. State the fact plainly instead: "removed at the user's request," "user-deleted, not a regression," or just describe the change with no attribution clause at all when the reason is self-evident from context.

Do not add AI attribution trailers to commit messages.

## Cadence

**One commit per "logical change" — but "logical change" means the resolved scope from the grouping decision order below, never "one fix" or "one file" by default.** Do not commit after each individual fix as you go; finish resolving the full scope the decision order below assigns to one commit, then commit once. Mid-task inconsistent state → do NOT commit.

**Grouping decision order — evaluate top to bottom; the first rule that matches decides and sets the commit's scope; the rest never get consulted. Determine the scope BEFORE fixing anything, so you know upfront whether you're building toward one commit or several — never commit reflexively after each individual fix lands:**

1. **User single-commit override.** If the user's request states or implies a single commit — "one commit", "commit it all together", "single commit for this", or equivalent — every change made to satisfy that request goes into exactly one commit, full stop. This overrides every rule below, including the findings-based one-per-finding default and the coupled/independent split test. It never overrides the test gate, the lint gate, or "never commit a broken/inconsistent state" — those still apply before the single commit is made.
2. **Ad hoc "fix X, and fix anything else you find" requests** (not a numbered findings list, not an audit/review output): fix everything found for that request, then make **one commit** covering the primary fix plus whatever related issues were fixed alongside it. This is not a findings-based fix-list (rule 4) even though multiple issues are involved — it is one user request with one scope.
3. **Bug fixes spanning multiple files/dirs — group by actual coupling, not by request wording or session:**
   - **Independent** (fixing bug A in `file1` does not require touching, does not depend on, and is not blocked by bug B in `dir1`) → **separate commits**, one per independent unit.
   - **Coupled** (bug B blocks bug A from being fixable, fixing A requires changes in `dir1` too, or the bugs share a root cause) → **one commit** covering every file the coupled fix touches, described as one bug-fix group.
   - Judge coupling from actual code/dependency relationships (call graph, shared state, blocking order) — never from "found in the same session" or "same file extension/directory."
4. **Findings-based work** (audits, code reviews, punch lists, numbered user fix-lists) is never "one logical change" by default. Each finding is independently fixable and independently verifiable — batching N findings into one commit because they share a file, subsystem, or session hides which findings actually landed and makes a bad fix silently swallow a good one. Default to **one commit per finding**; only combine findings when they are genuinely inseparable (the same line/block, or fixing one is impossible without the other) — this is the same coupling test as rule 3, applied at finding granularity.
5. **Feature work** — one commit for the whole feature: implement it completely, fix every bug that is part of, blocks, or directly affects that feature, then make one commit. Do not split a single feature into per-part, per-subtask, or per-file commits; the feature is the logical unit, not its internals. Bugs found incidentally that are unrelated to the feature do not go in the feature commit — see below.

**Before writing COMMIT_MESS for findings-based work:** re-list every finding by its original ID/number, then for each one grep/diff-check that its specific fix is actually present in the working tree — not just described in a prior message or agent report. A finding with no matching diff hunk is not fixed; do not include it in COMMIT_MESS as done, and do not commit until it's resolved or explicitly deferred (say so to the user, don't silently drop it).

**Unrelated bugs found while building a feature:** do not fix them inline and do not fold them into the feature commit. Log them to `TODO.AI.md` for a later, separate fix.

**Exception — app-breaking bugs found mid-feature:** if the bug breaks the build, crashes the app, or blocks the feature/app from functioning, fix it immediately, in place, before continuing. Committing a broken project is itself a bug — it violates "no partially implemented code."

## Who Commits

**Only the main session runs `gitcommit`, raw `git commit`, or raw `git push`.** The only raw-push exception is the exact remote branch deletion form `git -C <dir> push --delete <remote> <branch>`; subagents never run it. Agents and subagents — including forked agents — never commit or push. The main session reviews the full diff, writes `COMMIT_MESS`, and invokes the commit. Codex does not expose subagent identity to `PreToolUse`, so the `SubagentStart` hook injects this rule as context and the primary session enforces it through task assignment and review.

## Push Behavior

Normal push is immediate and irreversible. To skip: `touch .no_push` (confirm with user first). Remote branch deletion is the narrow raw-push exception and must use `git -C {dir} push --delete <remote> <branch>`. If a gitcommit push fails offline: run `gitcommit --dir {dir} push` later — do NOT recreate `COMMIT_MESS`.

## TODO.AI.md Completion

A committed TODO file must accurately describe unfinished work at the moment of the commit. Additions and removals belong in the same commit as the work they track.

| Rule | Requirement |
|------|-------------|
| **Same commit** | Delete a completed item from `TODO.AI.md` in the change that completes it, before writing `COMMIT_MESS`. |
| **Fail closed** | The removal lands only with a successful local commit. If a gate, hook, or commit fails, the task is not done: restore the item, fix the cause, and repeat. An offline push failure does not undo a successful commit or reopen its TODO item; push later as described above. |
| **Partly done** | Rewrite a partly completed item to describe the remaining work; never delete it or leave it unchanged. |
| **Already satisfied** | Remove an item found already satisfied in the commit that verifies it, and mention it in the commit message. |
| **New work** | Add a newly discovered task in the commit that discovers it, or fix it immediately. |
| **Removed, not marked** | Delete completed AI-owned TODO items; do not strike through or check them off. Mark human-owned `TODO.md` items done in place; never delete or empty them. |
| **Before every commit** | Re-read `TODO.AI.md`, `TODO.md`, and `PLAN.AI.md` when present. Confirm nothing completed remains open, nothing is marked done without implementation, and nothing was removed without being completed. Review `git diff -- TODO.AI.md`. |
| **Subagents** | Subagents never edit or commit TODO files; the primary session does so after reviewing the diff. |

Commit sequence: implement the task; update its TODO item in the same change before writing `COMMIT_MESS`; run `gitcommit`; if the local commit fails, restore the item and retry after fixing the cause. If the local commit succeeds but the push is offline, leave the item removed and push later. The final TODO item commit uses a title for the work and a bullet noting that the item was removed; never use a TODO status as its title.

## Pre-Commit Gates

**Sequence, every commit:**
1. `git status --porcelain` + `git diff --stat` — see actual changes
2. **Test gate** — `make test` (or language equivalent: `go test ./...`, `cargo test`, `pytest`, `npm test`; `script-collection` projects use `bash -n` plus ShellCheck through the test/lint gate wrapper; `spec-collection` projects have no runnable test — verify by re-reading the changed content) must pass — no exceptions, never skip to "save time"
3. **Lint gate** — run the applicable linters directly in the primary session through the test/lint gate wrapper: ShellCheck for scripts, containerized `golangci-lint` for Go, Clippy for Rust, `npm run lint` (Node/TS), `ruff check` + `ruff format --check` (Python), and per-format linters for `packaging` projects (`~/.codex/memory/project_type_conventions.md` § Type: packaging). A lint-agent report does not satisfy this gate. Linter findings are evaluated from the actual command result; any reported lint error blocks until fixed or explicitly classified by the project's lint configuration.
4. Write `{dir}/.git/COMMIT_MESS` from that output — every changed file described; never write from memory
5. **Doc-sync line** — for whichever of `IDEA.md`/`README.md` actually exists at `{dir}`'s root, add a status line: `- IDEA.md: updated (<what changed in Business Logic>)` or `- IDEA.md: N/A — no user-facing change` (same for `README.md`) — required by `enforce-doc-sync.sh`
6. Re-read `COMMIT_MESS` and compare against the diff — rewrite if anything is missing or wrong
7. Run `gitcommit --dir {dir} all`

**Wrapped gate commands count.** The gate hooks recognize test and lint commands on the host or behind supported container, VM, SSH, and shell wrappers, including options before verbs (`make -C dir test`, `go -C dir test`, `cargo +nightly test`). Test evidence includes project scripts such as `tests/run_tests.sh`, `tests/docker.sh`, `tests/incus.sh`, `tests/virt.sh`, `tests/e2e.sh`, `tests/**/*test*.sh`, `scripts/**/*test*.sh`, and bare `./test.sh`, `./tests.sh`, or `./run_tests.sh`; lint evidence includes `*lint*.sh` under `tests/` or `scripts/` and bare `./lint.sh`. These count when run directly, through `bash`/`sh`, from another directory, or behind a supported wrapper. `bash -n` is a syntax check and does not count as running a test script. Other test evidence includes jest/vitest/mocha, tox/nox, Python module tests, Maven/Gradle/SBT/Lein, Meson/Bazel, Bats/Ginkgo, Playwright/Cypress, Xcode, and the existing language runners. Lint evidence includes the convention linters plus mypy/pyright, ESLint/Prettier/TypeScript, Go linters, infra/docs checkers, Dart format checks, and Mix Dialyzer. Host rule: language toolchains, package managers and commands that execute project code run in a container; static text checkers such as shellcheck, shfmt, bash -n, hadolint, actionlint, yamllint, and markdownlint remain allowed on the host. A reader or printer before the gate command makes it data rather than evidence, so `docker run img echo go test` does not count. The wrapper records success only after the child exits zero.

**Explicit test/lint bypass — `TEST_LINT_GATE_OVERRIDE=1`:** When the user's message explicitly directs skipping tests or linters (for example, "skip tests," "skip linters," or "just commit it"), prefix the command with `TEST_LINT_GATE_OVERRIDE=1 gitcommit --dir {dir} all`. This skips the test gate, lint gate, and staged-workflow validation (`enforce-test-lint-gate.sh`, `validate-workflows.sh`) for that commit. It does not skip command-shape enforcement, `COMMIT_MESS` coverage, doc-sync status lines, message format, history-rewrite restrictions, or signing through `gitcommit`. The user's plain statement is enough; do not require them to confirm they already ran the checks. Never set the prefix on Codex's own initiative just because a gate blocked. Use the generic `BYPASS_HOOKS=1` only when the user explicitly directs a general Bash-hook bypass.

**Doc-sync gate (`enforce-doc-sync.sh`):** blocks `gitcommit --dir {dir} all` unless `{dir}/.git/COMMIT_MESS` carries an explicit status line for whichever of `IDEA.md`/`README.md` actually exists at `{dir}`'s root — a forced-acknowledgment gate, not a content-diff heuristic: it only checks a line is PRESENT, never that the claim is true. Accepted forms per file: `- IDEA.md: updated (<what changed in Business Logic>)` or `- IDEA.md: N/A — no user-facing change` (identically for `README.md`). Remember IDEA.md's own WHAT/HOW boundary — only Business Logic changes count as "updated"; a pure tooling/HOW change (e.g. a new hook, a build-script tweak) is legitimately `N/A`. A repo missing one or both files (script-collection/spec-collection projects, third-party forks) only needs to acknowledge whichever file is actually present — never both unconditionally. `DOC_SYNC_GATE_OVERRIDE=1` prefix (e.g. `DOC_SYNC_GATE_OVERRIDE=1 gitcommit --dir {dir} all`) bypasses the gate for that one call — same rule as `TEST_LINT_GATE_OVERRIDE=1`: user-directed only, never Codex's own initiative.

## Explicit Bash Hook Bypass

When the user explicitly directs bypassing hooks, prefix the one Bash command
with `BYPASS_HOOKS=1`. This skips the read-drift, test/lint, doc-sync, and
workflow-validation Bash PreToolUse hooks. Commit-shape, COMMIT_MESS coverage,
subagent, safety, and unknown hooks still run. It does not require project
`AGENTS.md`, `AI.md`, `SPEC.md`, `CLAUDE.md`, or `README.md`. Commit-shape
enforcement still requires commits to use `gitcommit --dir {project_dir} all`;
Codex sandbox and permission checks also remain active. Never add the prefix on
the agent's own initiative.
