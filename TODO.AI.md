# TODO.AI.md

## Repair spec-collection commit marker workflow

- Reproduce why `gitcommit --dir <template-repo> all` remains blocked by
  `enforce-test-lint-gate.sh` after the current session reads the template
  Markdown and runs the documented `SPEC_GUARD_ALLOW=1 true <repo-path>`
  marker command.
- The affected repositories are `/root/Projects/github/claudemgr/go` and
  `/root/Projects/github/claudemgr/rust`. Both contain modified root-level
  template Markdown files and are classified by the hook as `spec-collection`.
- The observed blocker says the root-level template spec has not been
  re-read, and explicitly says the test/lint wrapper does not record that
  marker. A successful `git diff --check` through the lint wrapper did not
  satisfy the separate spec-read marker.
- The source `home/hooks/spec-guard-mark.sh` accepts the documented no-op
  command and records the Git root under the current session ID. The source
  `home/hooks/enforce-test-lint-gate.sh` checks for that same session-scoped
  marker. In this Codex session, both the explicit `SPEC_GUARD_ALLOW=1`
  command and the documented `CODEX_HOOK_BYPASS=1 SPEC_GUARD_ALLOW=1`
  variant failed to make the marker visible to the commit gate. Determine
  whether the cause is hook deployment/version drift, session ID or cwd
  propagation, event ordering, or another mismatch before changing hook
  behavior.
- Fix and verify the marker workflow without weakening the read-before-edit
  or commit gates. Re-run the documented flow from a fresh session and
  confirm both template repositories pass the spec-collection gate before
  committing.
- After template commits succeed, copy `go/API.md` to every clean
  `apimgr/*/AI.md`, `go/SERVER.md` to every clean `webappsgo/*/AI.md`, and
  `rust/SERVER.md` to every clean `webappsrust/*/AI.md`. Preserve repositories
  with any existing working-tree changes; report those separately for later
  synchronization. Commit each clean project's AI.md update with
  `gitcommit --dir <project-dir> spec`.
