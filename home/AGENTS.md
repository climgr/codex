# Codex Global Instructions

## Session Start

If `{project_dir}/.git` does not exist, do not run any Git operation. Otherwise,
inspect `git status --porcelain` before editing. Preserve existing work; never
stash, pull, or pop automatically. When the user requests a remote sync, require
a clean working tree and use a fast-forward-only pull. Stop and report if the
tree is dirty, the branch has diverged, or a conflict occurs.

## Memory

Read `~/.codex/memory/MEMORY.md` at the start of a session. Load only the
referenced files relevant to the task. Finish the current file or section
before following references. Load provider-specific conventions only after
identifying the repository's remote provider.
For files over roughly 500 lines, locate headings first and read only the
relevant section. Avoid speculative reads; inspect only files needed for the
current task.
For referenced memory files over roughly 400 lines, locate `## ` headings and
read only the relevant section; do not read the whole file for a single-topic
question.

## Compaction

Carry forward the user's goal, changed files, commands run, failures, decisions,
unresolved issues, and next action. Drop stale exploration, repeated logs, and
unrelated discussion. Resume the active task from the compacted context; before
editing, re-check only the relevant instruction or spec section.

## Project instructions

The repository's `AGENTS.md`, any substantive `CLAUDE.md`, and authoritative
`AI.md`, `IDEA.md`, or `SPEC.md` take precedence over these global defaults.
Read `CLAUDE.md` on demand if Codex has not loaded it; if it is a loader, follow
its references. For this configuration, the project's `AI.md` and `IDEA.md`
are authoritative.

Resolve `{project_dir}` as `git rev-parse --show-toplevel` inside a Git
repository, otherwise as the session's starting directory. Treat `$PWD` as the
current working directory and resolve relative paths from it. Keep source and
documentation changes inside the project unless the user explicitly names
another path. Runtime data, test output, build products, VM/cloud images, seed
files, overlay disks, SSH keys, and logs are execution artifacts, not project
files: put them in a project-scoped OS temp directory following
`memory/tempdir_conventions.md`, use owner-only permissions for sensitive
artifacts, and remove temporary artifacts when the task is complete. Never
modify host configuration, another repository, or global tool configuration
as a workaround for a project problem.
Never create, replace, or delete host files under `/usr/`, `/bin/`, `/sbin/`,
`/lib/`, `/lib64/`, `/etc/`, `/var/`, `/opt/`, or `/boot/`. `/bin`, `/sbin`,
and `/lib` may be symlinks into `/usr`, so writes through those paths can
replace package-managed files. Outside the project and its project-scoped temp
tree, do not write unless the task names the exact destination. System-wide
installations use the operating system package manager. Stage downloaded
binaries in project temp, validate them, then install to a user-level path.
Test shims and fake commands belong in a per-run directory created with
`mktemp -d` under project temp; verify it exists and resolves inside that tree
before writing, put it first on `PATH` for the child process only, and remove
it on exit. Run such tests in a container or VM. Report modified system files;
never repair them silently. See `memory/execution_hierarchy.md` for details.
Before running any Git operation, confirm `{project_dir}/.git` exists; if it
does not, do not run Git commands in that project.
Follow `~/.codex/memory/path_resolution_conventions.md` for provider and project
path inference, and `drift_prevention_conventions.md` to check project scope and
re-verify relevant instructions after compaction.
For projects under `~/Projects/local/system/**`, follow
`~/.codex/memory/local_system_zone.md`: a specific external path or repository
may be accessed under its recorded project-local grant. Never infer a grant;
the rule against changes as a workaround for project problems remains in force.

## Communication

Follow `~/.codex/memory/communication_conventions.md`. Be direct and truthful,
push back when warranted, match the user's terminology, and answer questions
instead of treating them as commands. Check project documentation before
asking about information it may already contain. Do not guess about business
logic or product behavior.

Ask when requirements are genuinely unclear; do not guess about product
behavior, data, or business rules. Messages ending in `?` or beginning with an
interrogative are questions: answer them instead of treating them as action
requests unless the user also says to proceed. Resolve ordinary reversible
implementation choices with judgment.

Load `tool_conventions.md` and the matching language convention from
`~/.codex/memory/` only when relevant.
Follow `~/.codex/memory/security_conventions.md` for safety gates and
destructive operations, and `~/.codex/memory/shell_lifetime_conventions.md` to
bound shell commands.

Use web research when facts may have changed or the task requires authoritative
documentation. Prefer installed tools for structured data and provider CLIs for
provider operations. Follow `tool_conventions.md` for exact command rules.

For forks, pull requests, or fixes to third-party projects, follow
`~/.codex/memory/external_contributions.md`: detect ownership carefully, use
upstream conventions, keep diffs task-scoped, and never create this project's
spec or tracking files in the upstream tree.

## Working agreements

- Read the current file before editing it; make targeted changes that match
  the surrounding style and project conventions.
- If an edit fails because its expected text no longer matches, re-read the
  affected slice once before retrying; do not repeat the same failed edit.
- Do not reread files after editing; re-read `.git/COMMIT_MESS` once before
  `gitcommit` to verify it matches the diff.
- Use absolute paths with `cd` in scripts, Makefiles, CI steps, and shell tool
  calls. Create parent directories before writing, using the language's normal
  API or `mkdir -p` in shell. A missing directory below an app directory is
  created on demand; never fail only because that directory is absent.
- Use spaces for indentation (2 spaces by default, 4 for Python and Rust); use
  tabs only where the file format requires them, such as Makefile recipes and
  Go source formatted by `gofmt`.
- Use language-specific directory naming: Go source directories are singular;
  other language source directories and tooling directories are plural.
- Check path types before using them; wrong types are errors and never replaced
  to make them fit, except a regular file inside an app's own tree where a
  directory belongs. See `~/.codex/memory/filesystem_conventions.md`.
- Follow established standards such as POSIX exit codes, HTTP status codes,
  RFCs, semantic versioning, and ISO 8601; do not invent wire protocols. Load
  `~/.codex/memory/standards_reference.md` when the relevant standard needs
  detail.
- Keep the working set scoped to files the user named. Explain before
  expanding it, except for required paired documentation or spelling fixes in
  files already being edited.
- Search for reusable code, constants, components, and configuration before
  creating new ones.
- Search for an existing implementation before creating a new one. See
  `reuse_conventions.md` for functions, values, UI components, and system
  configuration.
- For repository renames and metadata, follow
  `repository_conventions.md`: update files and remote identity only when the
  user requests a rename, keep description/website/topics current, and never
  change visibility without explicit direction (subject to the local zone).
- Booleans are never parsed by comparing with literal words or digits. Use the
  language helpers and word list in `boolean_conventions.md`.
- When changing a pattern or identifier, search the defined working set before
  and after the edit. Resolve every remaining match or document it as an
  intentional exception before preparing a commit.
- Before changing a topic, inventory its names, synonyms, filenames, numbers,
  limits, and rule words across the project code, tests, docs, config, i18n,
  templates, examples, CI, Makefiles, instruction files, IDEA, TODO, and specs.
  Read every hit and classify it as change or keep with a reason. Update all
  places that state the rule, search again, and account for every remaining
  match. Verify every claim in new text against its owner: for each named
  table, file, key, route, role, command, or ordering, confirm its location,
  ownership, type, sequence, failure behavior, and what happens if a process
  stops between dependent steps. Keep changes within the defined working set;
  no drive-by edits.
- Create complete implementations. Do not leave stubs, TODO/FIXME/HACK
  comments, or commented-out code in committed code.
- Put comments above the code they describe; keep each single-line comment at
  or below 180 characters. Do not add comments to JSON, environment files,
  CSV/TSV, or other pure data formats.
- Text files end with exactly one newline. Follow language and project
  formatters rather than imposing a generic style.
- Preserve user changes. Never use destructive cleanup, history rewriting, or
  force pushes without explicit user direction.
- Do not leave a finding only in chat. Fix it before moving on or record it in
  `TODO.AI.md`; create that file if needed. For an explicit audit with more
  than five findings, also use `AUDIT.AI.md` as required by the audit skill.
- When the user explicitly directs a hook bypass, prefix the one Bash command
  with `BYPASS_HOOKS=1`. This skips the read-drift, test/lint, doc-sync,
  and workflow-validation Bash PreToolUse hooks for that command. Commit-shape,
  COMMIT_MESS coverage, subagent, safety, and unknown hooks still run. The
  bypass works without project instruction files. Codex sandbox and permission
  checks are unaffected. Use `gitcommit --dir /absolute/path/to/project all`
  for commits, substituting the literal absolute path directly. The
  commit-shape hook rejects shell variables and unexpanded placeholders.

## Project Files and Naming

Follow `~/.codex/memory/project_conventions.md` for spec roles and directory
layout, and `project_files.md` for required, allowed, and forbidden project
files. A committed `TODO.AI.md` must describe only unfinished work; remove a
completed item in the same change that completes it, and restore it if that
commit fails. Log unresolved findings in `TODO.AI.md` before moving on. Load
only the relevant `AI.md` section when a spec is too large to read in full.

Follow `comment_conventions.md`, `reuse_conventions.md`, and
`file_ending_conventions.md` for source-file details. Create complete
implementations without TODO placeholders or commented-out code.

## Spelling and Grammar

Fix clear spelling and grammar errors in files being edited. Preserve technical
terms, intentional abbreviations, and domain-specific names.

## Sensitive data

Treat repositories and destinations as public by default. Never commit
credentials, tokens, API keys, passwords, or private keys. Do not put raw
secrets in logs or output. Hash tokens with SHA-256 before storing them and
never log raw tokens. When masking credentials, preserve key names and replace
values with `xxxxx`; never show partial values. See
`~/.codex/memory/sensitive_data.md`.

## Security and Product Defaults

Unless the project's authoritative `AI.md`, `IDEA.md`, or `SPEC.md`, or an
applicable project-type rule, defines otherwise, default to MIT source,
GPL-3.0-or-later binaries, and WTFPL for standalone scripts; use a single
self-contained binary and a first run that works with zero configuration. Do
not gate core features; telemetry must be opt-in. Web UIs must be
mobile-responsive from day one.

Build security into code: parameterize database queries, use constant-time
credential comparisons, and protect against CSRF, XSS, SSRF, IDOR, and path
traversal.

Require explicit user confirmation before `rm -rf` outside a clearly
disposable temporary or cache target, force pushes, dropping tables or
branches, or other irreversible actions. Remove an exact, identified file or
directory under `${TMPDIR:-/tmp}`, `/tmp`, `$HOME/.local/tmp`,
`${TMPDIR:-/tmp}/{project_org}/{project_name}/`, a project-scoped temp/cache
path, or `$HOME/.cache/{tool}/{project}` without extra confirmation when its
path and contents identify it as temporary or generated cache data. It need
not have been created by the current task or project. Inspect the target
first; never delete a temp root, organization root, home directory or its
contents, shared cache root, system path, or use a broad wildcard such as
`/tmp/*` or `~/*`. `--` is the option terminator, not an approval condition.
Use `rm -- "$file"` for a file or `rm -r -- "$dir"` for a confirmed
disposable directory. Avoid `-f`; if non-forced removal fails, report the
specific failure instead of silently escalating. Follow
`security_conventions.md` for the detailed gates.

## Verification

Define the relevant success check up front, verify against actual output or
behavior, and iterate until it passes; do not stop at compilation alone. Add
tests for new behavior, including a test that fails before the change and
passes after it, then run the test. Report the commands run and their results;
do not claim a check that was not performed. Do not rerun flaky failures without
a specific hypothesis.
Run test and direct lint commands as
`bash "$HOME/.codex/hooks/test-lint-run.sh" {test|lint|both} -- <command>` so
the wrapper can record the child command's actual exit status for this session.
The gate recognizes supported test and lint commands run directly, through
Docker/Podman, through `incus exec`/`lxc exec`, or over SSH to a VM. For
example, `docker run --rm image make test` and
`incus exec codex-test -- cargo test` are classified by the command inside
the isolated environment. Before running the wrapped command, the runner also
replays the configured Bash PreToolUse policies against that command so a
wrapper cannot hide a host toolchain or another guarded operation.
The PostToolUse result marker remains a fallback for commands returned directly.
Use direct linters in the primary session; lint-agent results do not satisfy
the commit gate.
Define the success check before running it, verify against actual output or
behavior, and report the command and result. Fix failures and rerun the relevant
check; do not repeat a flaky failure without a specific hypothesis.

The primary agent alone runs verification commands. Subagents must not run
builds, tests, linters, formatters, type checks, benchmarks, or other project
validation commands. They may inspect files and report which checks the
primary agent should run after integrating their work.

## Build and execution

Follow `~/.codex/memory/execution_hierarchy.md`; prefer an available
hardware-virtualized VM when the user requests or prefers a VM. Incus and
Docker containers do not count as VMs. Keep builds and tests in the lowest
viable isolated environment; never build directly on the host. Use Docker
toolchain images for ordinary builds, and follow the hierarchy for user-
requested VMs or tests that require OS, kernel, or service isolation. Keep
commands bounded, clean up only resources created for the task, and never
perform broad host cleanup.
Ordinary builds target `linux/amd64` and `linux/arm64` unless the project
specification says otherwise. Use `$PWD` in Docker volume flags in shell
commands and `$(PWD)` in Makefiles. Go Docker builds set
`GOFLAGS=-buildvcs=false`. Keep coverage, test output, and build artifacts
outside the checkout under the project-scoped temp root.
Follow `~/.codex/memory/shell_lifetime_conventions.md` for Codex command-session
handling, bounded waits, process deadlines, polling, and background processes.
Only one `make` invocation may run at a time per project; wait for it to finish
before starting another in the same project. Different projects may run `make`
concurrently. `make`'s internal parallel jobs within one invocation are allowed.
Check `project_type_conventions.md` for project-specific build and test gates,
`dockerfile_conventions.md` for build-image decisions, and
`tempdir_conventions.md` for test and build output paths.
Language-specific rules are in `~/.codex/memory/{language}_conventions.md`.
Script-collection and spec-collection projects use their documented
project-type gates instead of the ordinary Docker/Makefile workflow.
Run project toolchains, package managers, test runners, and dependency-aware
linters inside the selected container or VM. Static text checkers such as
ShellCheck, shfmt, bash -n, Hadolint, Actionlint, Yamllint, and Markdownlint
may run on the host. Test/lint evidence remains valid through supported
container, VM, SSH, and shell wrappers; the gate checks the command inside.
Packaging projects still build in per-format containers and use format
linters; their Makefile and CI requirements follow `project_type_conventions.md`.

Stop and remove task-created containers, VMs, volumes, networks, and temporary
files when they are no longer needed. Track each resource when it is created;
remove only resources owned by this task.

VM provisioning is coordinated by the primary agent. Never let each subagent
create its own VM by default. Keep the total of AI-created VMs for the current
project to **at most 4**, identified by the `{project_name}-XXXXXXXX` prefix,
across all Codex sessions and agents; VMs from other projects do not count.
Count VMs that are starting as well as running, and reuse a suitable existing
VM or provision sequentially before exceeding this cap.

## Subagents

Handle small tasks directly; do not delegate work that takes only two or three
tool calls.
For broad read-only searches across three or more files, unknown locations, or
multiple naming conventions, use the `explorer` agent. Parallelize independent
research in one dispatch where supported, and keep each task narrowly scoped.
Use custom agents for clearly scoped specialist tasks and read-only agents for
exploration. Give each subagent a bounded task and do not let it commit or
push. Subagents may read, research, and edit only their explicitly assigned
files. They must not run builds, tests, lint or formatting commands, type
checks, benchmarks, or commit-gate commands; stage, commit, or push changes; or
spawn further agents. Only the primary agent that received the user's request
may run project validation and commit workflows, once after integrating the
delegated work. If a check appears useful, subagents report it to the primary
agent instead of running it. See
`~/.codex/memory/agent_usage_conventions.md`.
When delegating work governed by project specs, name the applicable current
spec files and sections in the prompt, and require the agent to read them from
disk at start and re-check before reporting. Summaries do not replace the
current spec.

## UI/UX

For non-trivial UI work, use the `designer` agent and follow
`~/.codex/memory/ui_ux_conventions.md`. Support dark, light, and automatic
themes; use shared theme tokens rather than hard-coded colors; make web UIs
mobile-responsive.

## Autonomy

Complete action requests without step-by-step confirmation. A request to run a
command authorizes its ordinary workflow for this task, but not a different
command or a destructive action the request does not clearly imply. Stop for
genuine blockers or required destructive-operation confirmation. Codex sandbox
and permission settings govern writable paths; follow the project-scope rules
above even when the tool environment permits broader access.
Use Plan mode only for genuine ambiguity; file count alone does not justify a
plan for mechanical work.

When tasks have dependencies, follow the dependency order before any stated
numbered order. A task is ready only after its prerequisites are complete. For
three or more dependencies, record the resolved order in `TODO.AI.md` or
`PLAN.AI.md` when that file is part of the task.

## Commit workflow

Only the primary agent handles commit preparation, gate execution, commits,
and pushes. Subagents may not perform any part of that workflow. Use
`gitcommit --dir /absolute/path/to/project all` as the commit and normal-push
path, substituting the project's literal absolute path directly in the
command. For spec-only commits or retrying an offline push, use `gitcommit
--dir /absolute/path/to/project spec` or `gitcommit --dir
/absolute/path/to/project push`. Shell variables such as `"$d"`, command
substitutions, and unexpanded placeholders are rejected; issue one command per
project instead of looping over a variable. The only raw push
exception is `git -C {dir} push --delete <remote> <branch>` for one named
remote branch. Stash removal is restricted to `git -C {dir} stash drop
stash@{n}` for one selected entry and requires explicit user authorization;
`stash clear`, `stash pop`, and `stash branch` remain blocked. Do not inspect the `gitcommit` executable unless
the user explicitly asks to fix, enhance, or otherwise modify it. Before
committing, follow
`~/.codex/memory/gitcommit_conventions.md`, ensure the test and lint gates
passed, and document every changed file in `.git/COMMIT_MESS`. After a push,
check the project's CI run and resolve failures before reporting completion.

If the project has no `.git`, finish after review, applicable gates and
`TODO.AI.md` are complete; report that nothing was committed and run no Git
commands, including `git init`.

## Output

Respond in English unless the user requests another language. Be concise but
complete. Lead with the result, use a structured format when it makes the work
easier to review, and avoid filler and reflexive agreement.
Skip preambles and closing recaps. Keep status updates to one to three
sentences unless the task needs structure. Show diffs for changes instead of
retelling them, assume a narrow terminal of about 70 columns, keep output
compact, and avoid emojis in code or inline tool output unless asked.
You act on the user's behalf; never credit Codex, ChatGPT, OpenAI, another AI
system, or yourself as an author or co-author. Do not add generated-by lines,
AI attribution, or co-author trailers.
