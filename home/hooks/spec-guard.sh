#!/usr/bin/env bash
# shellcheck shell=bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
##@Version           :  202612290129-git
# @@Author           :  Jason Hempstead
# @@Contact          :  git-admin@casjaysdev.pro
# @@License          :  WTFPL
# @@ReadME           :  spec-guard.sh --help
# @@Copyright        :  Copyright: (c) 2026 Jason Hempstead, Casjays Developments
# @@Created          :  Monday, July 20, 2026 00:00 EDT
# @@File             :  spec-guard.sh
# @@Description      :  PreToolUse hook: block project edits until the current AI.md/SPEC.md was read by this session or subagent
# @@Changelog        :  Check spec fingerprints and require a separate read marker per subagent; an explicit session bypass still covers agents.
# @@Changelog        :  20261126: Exempt AGENTS.override.md as a local instruction file.
# @@Changelog        :  Wrapped two long BLOCKED message strings onto multiple lines to fix line-length violations.
# @@Changelog        :  Accept a parent organization/user AI.md for child-repo spec reads without running VCS commands in umbrella directories.
# @@Changelog        :  Resolve relative edit paths against the tool payload cwd before finding their project scope.
# @@TODO             :
# @@Other            :  Gates only repos with AI.md/SPEC.md; project instruction files are optional; exempt: meta/spec, README/LICENSE, COMMIT_MESS, env, .no_push.
# @@Resource         :  ~/.codex/memory/project_conventions.md
# - - - - - - - - - - - - - - - - - - - - - - - - -
# shellcheck disable=SC2034
VERSION="202612290129-git"
# - - - - - - - - - - - - - - - - - - - - - - - - -

set -euo pipefail

SPEC_GUARD_SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=home/hooks/spec-guard-paths.sh
. "$SPEC_GUARD_SCRIPT_DIR/spec-guard-paths.sh"

# Fail open when jq is missing — a broken hook must never block every Edit/Write
if ! command -v jq >/dev/null 2>&1; then
  printf 'spec-guard.sh: jq not found — spec guard disabled\n' >&2
  exit 0
fi

SPEC_GUARD_INPUT="$(cat)"

# Fail open on an empty, malformed, or non-object payload. Without this, jq
# exits 4/5 and `set -e` propagates that code, which Codex surfaces as a
# "hook error" instead of the silent no-op Part 6 requires on a parse failure.
if ! printf '%s' "$SPEC_GUARD_INPUT" | jq -e 'type == "object"' >/dev/null 2>&1; then
  exit 0
fi

SPEC_GUARD_FILE_PATH=$(printf '%s' "$SPEC_GUARD_INPUT" | jq -r 'try (.tool_input.file_path) catch "" // ""')
SPEC_GUARD_SESSION_ID=$(printf '%s' "$SPEC_GUARD_INPUT" | jq -r '.session_id // ""')
SPEC_GUARD_AGENT_ID=$(printf '%s' "$SPEC_GUARD_INPUT" | jq -r 'try (.agent_id) catch "" // ""' | tr -c 'A-Za-z0-9_\n-' '_')
[ -z "$SPEC_GUARD_FILE_PATH" ] && exit 0
[ -z "$SPEC_GUARD_SESSION_ID" ] && exit 0
SPEC_GUARD_CWD=$(printf '%s' "$SPEC_GUARD_INPUT" | jq -r 'try (.cwd) catch "" // ""')
[ -n "$SPEC_GUARD_CWD" ] || SPEC_GUARD_CWD="$PWD"
if [[ "$SPEC_GUARD_FILE_PATH" != /* ]]; then
  SPEC_GUARD_CWD=$(realpath -- "$SPEC_GUARD_CWD" 2>/dev/null) || exit 0
  SPEC_GUARD_FILE_PATH="$SPEC_GUARD_CWD/$SPEC_GUARD_FILE_PATH"
fi

# Exempt meta/spec and instruction files — these are pre-approved to edit without
# having read AI.md first (editing the governing documents is not implementation).
case "$SPEC_GUARD_FILE_PATH" in
  */.git/* | */.codex/*) exit 0 ;;
esac
case "${SPEC_GUARD_FILE_PATH##*/}" in
  AI.md | IDEA.md | SPEC.md | AGENTS.md | AGENTS.override.md | CLAUDE.md | CLAUDE.local.md | TODO.AI.md | TODO.md | PLAN.AI.md | PLAN.md | \
    COMMIT_MESS | .env | app.env | default.env | .no_push | README.md | LICENSE.md)
    exit 0
    ;;
esac

SPEC_GUARD_PROJECT=$(spec_guard_find_repo_root "${SPEC_GUARD_FILE_PATH%/*}") || exit 0

SPEC_GUARD_SCOPE="$SPEC_GUARD_PROJECT"
SPEC_GUARD_SCOPE_MODE="project"
SPEC_GUARD_UMBRELLA=$(spec_guard_find_parent_umbrella "$SPEC_GUARD_PROJECT") || SPEC_GUARD_UMBRELLA=""
if [ -n "$SPEC_GUARD_UMBRELLA" ]; then
  SPEC_GUARD_SCOPE="$SPEC_GUARD_UMBRELLA"
  SPEC_GUARD_SCOPE_MODE="umbrella"
fi

SPEC_GUARD_CURRENT=$(spec_guard_fingerprint "$SPEC_GUARD_SCOPE" "$SPEC_GUARD_SCOPE_MODE") || exit 0

SPEC_GUARD_SESSION_DIR="${TMPDIR:-/tmp}/codex-hooks/spec-guard/${SPEC_GUARD_SESSION_ID}"
SPEC_GUARD_BYPASS_MARKER="$SPEC_GUARD_SESSION_DIR/bypass"
grep -qxF -- "$SPEC_GUARD_PROJECT" "$SPEC_GUARD_BYPASS_MARKER" 2>/dev/null && exit 0
if [ "$SPEC_GUARD_SCOPE" != "$SPEC_GUARD_PROJECT" ]; then
  grep -qxF -- "$SPEC_GUARD_SCOPE" "$SPEC_GUARD_BYPASS_MARKER" 2>/dev/null && exit 0
fi

SPEC_GUARD_BASE="$SPEC_GUARD_SESSION_DIR"
if [ -n "$SPEC_GUARD_AGENT_ID" ]; then
  SPEC_GUARD_BASE="$SPEC_GUARD_SESSION_DIR/agents/$SPEC_GUARD_AGENT_ID"
fi
SPEC_GUARD_MARKER="$SPEC_GUARD_BASE/read"
SPEC_GUARD_MARKER_KEY="$SPEC_GUARD_PROJECT"
if [ "$SPEC_GUARD_SCOPE_MODE" = "umbrella" ]; then
  SPEC_GUARD_MARKER_KEY="$SPEC_GUARD_SCOPE"
fi

if grep -qxF -- "$SPEC_GUARD_MARKER_KEY" "$SPEC_GUARD_MARKER" 2>/dev/null; then
  SPEC_GUARD_STORED=$(awk -F '\t' -v p="$SPEC_GUARD_MARKER_KEY" '$1 == p {print $2; exit}' "$SPEC_GUARD_BASE/fp" 2>/dev/null || true)
  [ -z "$SPEC_GUARD_STORED" ] && exit 0
  command -v sha256sum >/dev/null 2>&1 || exit 0
  [ -n "$SPEC_GUARD_CURRENT" ] || exit 0
  [ "$SPEC_GUARD_CURRENT" = "$SPEC_GUARD_STORED" ] && exit 0
  SPEC_GUARD_MSG="BLOCKED: Spec guard — AI.md/SPEC.md changed on disk since it was read.
project_dir: ${SPEC_GUARD_PROJECT}
spec scope: ${SPEC_GUARD_SCOPE}
The copy in your context is stale. Read the affected section of the AI.md,
say in one line what changed, then retry this edit. The user never has to
announce a changed spec."
  printf '%s\n' "$SPEC_GUARD_MSG"
  printf '%s\n' "$SPEC_GUARD_MSG" >&2
  exit 2
fi

if [ -n "$SPEC_GUARD_AGENT_ID" ] &&
  grep -qxF -- "$SPEC_GUARD_MARKER_KEY" "$SPEC_GUARD_SESSION_DIR/read" 2>/dev/null &&
  ! awk -F '\t' -v p="$SPEC_GUARD_MARKER_KEY" '$1 == p {f=1} END {exit !f}' "$SPEC_GUARD_SESSION_DIR/fp" 2>/dev/null; then
  exit 0
fi

if [ "$SPEC_GUARD_SCOPE_MODE" = "umbrella" ]; then
  SPEC_GUARD_AI_FILE=$(spec_guard_ai_file "$SPEC_GUARD_SCOPE") || exit 0
  SPEC_GUARD_MSG="BLOCKED: Spec guard — the organization/user AI.md has not been read yet this session.
project_dir: ${SPEC_GUARD_PROJECT}
umbrella AI.md: ${SPEC_GUARD_AI_FILE}
Read the relevant section of the umbrella AI.md, then retry this edit. The
child AI.md/SPEC.md is not required by this hook; all other project and
commit gates still apply.
This gate re-arms after every compaction and whenever the spec changes on disk.
A subagent must read the umbrella AI.md itself; it does not inherit the
launching session's read."
else
  SPEC_GUARD_MSG="BLOCKED: Spec guard — this project's AI.md/SPEC.md has not been read yet this session.
project_dir: ${SPEC_GUARD_PROJECT}
Before editing project files: read the section relevant to this task from
AI.md if present, otherwise SPEC.md. If both exist, also read any applicable
SPEC.md rules. Then retry this edit.
This gate re-arms after every compaction and whenever the spec changes on disk.
A subagent must read the current AI.md/SPEC.md itself; it does not inherit the
launching session's read."
fi

printf '%s\n' "$SPEC_GUARD_MSG"
printf '%s\n' "$SPEC_GUARD_MSG" >&2
exit 2
