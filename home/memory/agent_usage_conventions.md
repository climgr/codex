---
name: Agent usage conventions
description: model inheritance, the hard no-subagent-commit and no-subagent-gates rules, why a "no edits" instruction isn't enforcement, fork/subagent scope discipline, and preferring smaller scoped units of work
type: user
---

# Agent Usage Conventions

## Prefer Smaller, Scoped Units of Work

Split work into the smallest independently-reviewable units instead of one
large task, both when delegating and when executing directly:

- **Delegating to an agent** — scope each dispatch to one file, one finding,
  or one clearly-bounded subtask rather than a single prompt covering many
  files or many unrelated changes. A narrower prompt is easier to verify
  against the real diff and keeps a bad edit contained to one unit instead of
  buried in a large one.
- **An agent's own execution** — when a task would touch many files or
  produce a large diff/output, work and report in batches (e.g. one logical
  group at a time) rather than accumulating one massive change before
  surfacing anything. This applies to the invoking session too: prefer
  several small, reviewable commits/edits over one sprawling pass, per the
  commit-grouping rules in `gitcommit_conventions.md`.
- **Why** — smaller units are easier to verify against ground truth, cheaper
  to redo when wrong, and don't force reviewing (or discarding) unrelated
  work together with a mistake.

This is a general principle, not a hard size threshold — use judgment on
where a task naturally splits; don't fragment a single coupled change just to
hit a smaller unit count.

## Model Inheritance

The user chooses the model, never this config. Every agent inherits the
session's model: no `model:` in agent frontmatter, no per-spawn `model`
override on the Agent tool, and no `model` or `fallbackModel` in
`settings.json`, unless the user explicitly asks for one. Cost control comes
from scoped units of work, not from picking a cheaper model for the user.

## Agents Never Commit

**Hard workflow rule, no exceptions.** Every agent/subagent type, including
forked agents, edits and reports back only; only the main session reviews the
full diff, writes `COMMIT_MESS`, and runs `gitcommit`. Agents never write
`COMMIT_MESS`; a message-drafting agent returns proposed text to the primary
session. Codex's `SubagentStart` hook injects these boundaries, but Codex does
not expose subagent identity during `PreToolUse`, so this is not a hard
pre-execution block. The primary session enforces the rule through task
assignment and review.

## Agents Never Run Tests, Builds, or Gates

**Hard rule.** A subagent never runs `make`, a test runner, the lint gate, or
any build/commit gate. Self-Validation and the pre-commit gates belong to the
main session, which runs them once after reviewing the whole diff — N agents
each running the suite multiplies cost and races on shared caches, and an
agent mid-task can report green or red on code that is only partly written.
An agent edits the files in its scope, reports back what it changed, and
names the gate commands the main session should run. This is a workflow rule for Codex agents. Codex has no equivalent pre-tool
hook in this configuration that reliably distinguishes delegated agent tool
calls, so the primary session must enforce it when assigning work. A prompt
that tells an agent to "run the tests" does not override the rule.

Claude's `no-subagent-gates.sh` and `no-subagent-commit.sh` rely on
`agent_id` during `PreToolUse` to block subagent commands before they run.
Codex exposes `agent_id` at `SubagentStart` and `SubagentStop`, but not in
`PreToolUse`; a stop hook runs after the command and cannot enforce the same
pre-execution block. The Codex `SubagentStart` hook injects these work
boundaries into each delegated agent's context, and the primary session also
enforces them through task assignment and review. `lint-agent-mark.sh` is not
ported because this project's commit gate requires direct lint runs; an agent
report cannot satisfy it. The primary session runs direct linters.
`herdr-agent-state.sh` is installed and managed by
the Herdr integration to report Claude sessions to Herdr, so it is not a user
rule to copy into Codex configuration.

## "No Edits" in a Prompt Is Not Enforcement

A "research-only"/"no edits" instruction in a prompt is a request the agent
can ignore, not enforcement. Any agent/fork keeps whatever tools its type
grants regardless of prompt wording — a fork or `general-purpose` agent told
not to edit still holds Edit/Write and may use them anyway. For work that
must not touch files, spawn an agent type that mechanically lacks Edit/Write
(`explorer`/`Explore`) instead of trusting phrasing — that's a tool-level
guarantee, not a hope. When a fork with write access is used anyway (e.g.
because the task might need one), treat every edit it makes as an unreviewed
proposal: diff it, verify it against the real file, and decide
keep/revise/discard yourself before it's ever part of a commit — never
assume "told not to edit" means it didn't.

## Fork/Subagent Scope Discipline

Fork/subagent scope is exactly the file(s)/task named in its prompt, including
the current spec files and sections to read from disk per
`drift_prevention_conventions.md` → Newest Spec Files — no drift, no
self-directed coordination. An agent must never edit a file outside
what it was explicitly assigned, never spawn further agents on its own
initiative, and never narrate, decide for, or report on sibling agents' work
or status — orchestrating multiple agents is the invoking session's job
alone. A fork inherits the full conversation, including messages to and from
other agents, and can mistake that shared context for a mandate to act as
coordinator; it has none. Catching this mid-task means correcting it
immediately (tell the agent to stop and stay in its lane) and independently
re-verifying anything it already touched outside scope.
