#!/usr/bin/env bash
# shellcheck shell=bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
##@Version           :  202612290129-git
# @@Author           :  Jason Hempstead
# @@Contact          :  git-admin@casjaysdev.pro
# @@License          :  WTFPL
# @@ReadME           :  spec-guard-mark.sh --help
# @@Copyright        :  Copyright: (c) 2026 Jason Hempstead, Casjays Developments
# @@Created          :  Monday, July 20, 2026 00:00 EDT
# @@File             :  spec-guard-mark.sh
# @@Description      :  Record current spec reads and user-directed guard bypasses per session/agent
# @@Changelog        :  Record a sha256 of AI.md/SPEC.md alongside read markers; subagents require their own reads unless the session used the explicit guard bypass.
# @@Changelog        :  realpath-normalise the recorded project path so it matches enforce-test-lint-gate.sh's realpath comparison under symlinked checkouts; accept the narrow SPEC_GUARD_ALLOW no-op command.
# @@Changelog        :  20261129: Fall back to the hook process cwd when the payload omits cwd, so the SPEC_GUARD_ALLOW no-op can record its project marker.
# @@Changelog        :  Use a parent organization/user AI.md marker for child repos and resolve repo paths without VCS commands.
# @@Changelog        :  Require the selected umbrella AI.md path and root-level project spec path to match the file actually read.
# @@Changelog        :  20261126: Treat AGENTS.override.md as meta, not as a spec-collection marker.
# @@TODO             :
# @@Other              :  Pairs with spec-guard.sh (checks this marker) and enforce-test-lint-gate.sh (reuses it for the spec-collection branch).
# @@Resource         :  ~/.codex/memory/project_conventions.md
# - - - - - - - - - - - - - - - - - - - - - - - - -
# shellcheck disable=SC2034
VERSION="202612290129-git"
# - - - - - - - - - - - - - - - - - - - - - - - - -

set -euo pipefail

SPEC_GUARD_MARK_SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=home/hooks/spec-guard-paths.sh
. "$SPEC_GUARD_MARK_SCRIPT_DIR/spec-guard-paths.sh"

# Fail open when jq is missing — a broken hook must never block every Read call
if ! command -v jq >/dev/null 2>&1; then
  printf 'spec-guard-mark.sh: jq not found — spec guard disabled\n' >&2
  exit 0
fi

SPEC_GUARD_MARK_INPUT="$(cat)"

# Fail open on an empty, malformed, or non-object payload. Without this, jq
# exits 4/5 and `set -e` propagates that code, which Codex surfaces as a
# "hook error" instead of the silent no-op Part 6 requires on a parse failure.
if ! printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -e 'type == "object"' >/dev/null 2>&1; then
  exit 0
fi

SPEC_GUARD_MARK_TOOL_NAME=$(printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -r 'try (.tool_name) catch "" // ""')
SPEC_GUARD_MARK_SESSION_ID=$(printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -r 'try (.session_id) catch "" // ""')
SPEC_GUARD_MARK_AGENT_ID=$(printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -r 'try (.agent_id) catch "" // ""' | tr -c 'A-Za-z0-9_\n-' '_')
[ -z "$SPEC_GUARD_MARK_SESSION_ID" ] && exit 0

spec_guard_record_project() {
  local SPEC_GUARD_RECORD_PROJECT="$1"
  local SPEC_GUARD_RECORD_BASE="${TMPDIR:-/tmp}/codex-hooks/spec-guard"
  local SPEC_GUARD_RECORD_DIR="${SPEC_GUARD_RECORD_BASE}/${SPEC_GUARD_MARK_SESSION_ID}"
  local SPEC_GUARD_RECORD_SESSION_DIR="$SPEC_GUARD_RECORD_DIR"
  local SPEC_GUARD_RECORD_AGENT_ID="${2:-}"
  local SPEC_GUARD_RECORD_FINGERPRINT="${3:-0}"
  local SPEC_GUARD_RECORD_SCOPE="${4:-$SPEC_GUARD_RECORD_PROJECT}"
  local SPEC_GUARD_RECORD_MODE="${5:-project}"
  if [ -n "$SPEC_GUARD_RECORD_AGENT_ID" ]; then
    SPEC_GUARD_RECORD_DIR="$SPEC_GUARD_RECORD_DIR/agents/$SPEC_GUARD_RECORD_AGENT_ID"
  fi
  local SPEC_GUARD_RECORD_MARKER="${SPEC_GUARD_RECORD_DIR}/read"

  mkdir -p "$SPEC_GUARD_RECORD_DIR"
  chmod 700 "${TMPDIR:-/tmp}/codex-hooks" "$SPEC_GUARD_RECORD_BASE" "$SPEC_GUARD_RECORD_DIR" 2>/dev/null || true
  find "$SPEC_GUARD_RECORD_BASE" -mindepth 1 -maxdepth 1 -type d -mtime +1 -exec rm -rf -- {} + 2>/dev/null || true
  grep -qxF -- "$SPEC_GUARD_RECORD_PROJECT" "$SPEC_GUARD_RECORD_MARKER" 2>/dev/null ||
    printf '%s\n' "$SPEC_GUARD_RECORD_PROJECT" >>"$SPEC_GUARD_RECORD_MARKER"

  if [ "$SPEC_GUARD_RECORD_FINGERPRINT" = "1" ]; then
    if [ -z "$SPEC_GUARD_RECORD_AGENT_ID" ] &&
      grep -qxF -- "$SPEC_GUARD_RECORD_PROJECT" "$SPEC_GUARD_RECORD_SESSION_DIR/bypass" 2>/dev/null; then
      awk -v p="$SPEC_GUARD_RECORD_PROJECT" '$0 != p' "$SPEC_GUARD_RECORD_SESSION_DIR/bypass" \
        >"$SPEC_GUARD_RECORD_SESSION_DIR/bypass.tmp" &&
        mv -f -- "$SPEC_GUARD_RECORD_SESSION_DIR/bypass.tmp" "$SPEC_GUARD_RECORD_SESSION_DIR/bypass"
    fi
  else
    grep -qxF -- "$SPEC_GUARD_RECORD_PROJECT" "$SPEC_GUARD_RECORD_SESSION_DIR/bypass" 2>/dev/null ||
      printf '%s\n' "$SPEC_GUARD_RECORD_PROJECT" >>"$SPEC_GUARD_RECORD_SESSION_DIR/bypass"
  fi

  if [ "$SPEC_GUARD_RECORD_FINGERPRINT" = "1" ] && command -v sha256sum >/dev/null 2>&1; then
    local SPEC_GUARD_RECORD_HASH SPEC_GUARD_RECORD_FP
    SPEC_GUARD_RECORD_HASH=$(spec_guard_fingerprint "$SPEC_GUARD_RECORD_SCOPE" "$SPEC_GUARD_RECORD_MODE") || SPEC_GUARD_RECORD_HASH=""
    if [ -n "$SPEC_GUARD_RECORD_HASH" ]; then
      SPEC_GUARD_RECORD_FP="$SPEC_GUARD_RECORD_DIR/fp"
      {
        awk -F '\t' -v p="$SPEC_GUARD_RECORD_PROJECT" '$1 != p' "$SPEC_GUARD_RECORD_FP" 2>/dev/null || true
        printf '%s\t%s\n' "$SPEC_GUARD_RECORD_PROJECT" "$SPEC_GUARD_RECORD_HASH"
      } >"$SPEC_GUARD_RECORD_FP.tmp" && mv -f -- "$SPEC_GUARD_RECORD_FP.tmp" "$SPEC_GUARD_RECORD_FP"
    fi
  fi
}

if [ "$SPEC_GUARD_MARK_TOOL_NAME" = "Bash" ]; then
  SPEC_GUARD_MARK_COMMAND=$(printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -r 'try (.tool_input.command) catch "" // ""')
  SPEC_GUARD_MARK_CWD=$(printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -r 'try (.cwd) catch "" // ""')
  [ -n "$SPEC_GUARD_MARK_CWD" ] || SPEC_GUARD_MARK_CWD="$PWD"
  if [[ ! "$SPEC_GUARD_MARK_COMMAND" =~ ^(BYPASS_HOOKS=1[[:space:]]+)?SPEC_GUARD_ALLOW=1[[:space:]]+true([[:space:]]+/[A-Za-z0-9._/-]+)*$ ]]; then
    exit 0
  fi

  read -r -a SPEC_GUARD_MARK_WORDS <<<"$SPEC_GUARD_MARK_COMMAND"
  SPEC_GUARD_MARK_FIRST_PATH=2
  [ "${SPEC_GUARD_MARK_WORDS[0]}" = "BYPASS_HOOKS=1" ] && SPEC_GUARD_MARK_FIRST_PATH=3
  SPEC_GUARD_MARK_TARGETS=("$SPEC_GUARD_MARK_CWD")
  for SPEC_GUARD_MARK_WORD in "${SPEC_GUARD_MARK_WORDS[@]:$SPEC_GUARD_MARK_FIRST_PATH}"; do
    [ -d "$SPEC_GUARD_MARK_WORD" ] && SPEC_GUARD_MARK_TARGETS+=("$SPEC_GUARD_MARK_WORD")
  done

  for SPEC_GUARD_MARK_TARGET in "${SPEC_GUARD_MARK_TARGETS[@]}"; do
    [ -n "$SPEC_GUARD_MARK_TARGET" ] || continue
    SPEC_GUARD_MARK_PROJECT=$(spec_guard_find_repo_root "$SPEC_GUARD_MARK_TARGET") ||
      SPEC_GUARD_MARK_PROJECT="$SPEC_GUARD_MARK_TARGET"
    SPEC_GUARD_MARK_PROJECT=$(realpath -- "$SPEC_GUARD_MARK_PROJECT" 2>/dev/null) || :
    [ -n "$SPEC_GUARD_MARK_PROJECT" ] && spec_guard_record_project "$SPEC_GUARD_MARK_PROJECT"
  done
  exit 0
fi

SPEC_GUARD_MARK_FILE_PATH=$(printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -r 'try (.tool_input.file_path) catch "" // ""')
[ -z "$SPEC_GUARD_MARK_FILE_PATH" ] && exit 0
SPEC_GUARD_MARK_CWD=$(printf '%s' "$SPEC_GUARD_MARK_INPUT" | jq -r 'try (.cwd) catch "" // ""')
[ -n "$SPEC_GUARD_MARK_CWD" ] || SPEC_GUARD_MARK_CWD="$PWD"
if [[ "$SPEC_GUARD_MARK_FILE_PATH" != /* ]]; then
  SPEC_GUARD_MARK_CWD=$(realpath -- "$SPEC_GUARD_MARK_CWD" 2>/dev/null) || exit 0
  SPEC_GUARD_MARK_FILE_PATH="$SPEC_GUARD_MARK_CWD/$SPEC_GUARD_MARK_FILE_PATH"
fi

SPEC_GUARD_MARK_BASENAME="${SPEC_GUARD_MARK_FILE_PATH##*/}"
SPEC_GUARD_MARK_DIRNAME="${SPEC_GUARD_MARK_FILE_PATH%/*}"

SPEC_GUARD_MARK_PROJECT=$(spec_guard_find_repo_root "$SPEC_GUARD_MARK_DIRNAME") || :
if [ -z "$SPEC_GUARD_MARK_PROJECT" ]; then
  if [ "$SPEC_GUARD_MARK_BASENAME" = "AI.md" ]; then
    SPEC_GUARD_MARK_SCOPE="$SPEC_GUARD_MARK_DIRNAME"
    if [ "${SPEC_GUARD_MARK_SCOPE##*/}" = ".github" ]; then
      SPEC_GUARD_MARK_SCOPE="${SPEC_GUARD_MARK_SCOPE%/*}"
    fi
    SPEC_GUARD_MARK_SCOPE=$(realpath -- "$SPEC_GUARD_MARK_SCOPE" 2>/dev/null) || exit 0
    SPEC_GUARD_MARK_EXPECTED=$(spec_guard_ai_file "$SPEC_GUARD_MARK_SCOPE") || exit 0
    SPEC_GUARD_MARK_EXPECTED=$(realpath -- "$SPEC_GUARD_MARK_EXPECTED" 2>/dev/null) || exit 0
    SPEC_GUARD_MARK_FILE_PATH=$(realpath -- "$SPEC_GUARD_MARK_FILE_PATH" 2>/dev/null) || exit 0
    [ "$SPEC_GUARD_MARK_EXPECTED" = "$SPEC_GUARD_MARK_FILE_PATH" ] || exit 0
    spec_guard_record_project "$SPEC_GUARD_MARK_SCOPE" "$SPEC_GUARD_MARK_AGENT_ID" 1 "$SPEC_GUARD_MARK_SCOPE" umbrella
  fi
  exit 0
fi

# Child AI.md/SPEC.md reads do not satisfy a parent umbrella's required read.
if spec_guard_find_parent_umbrella "$SPEC_GUARD_MARK_PROJECT" >/dev/null 2>&1; then
  exit 0
fi
# Symlink-normalise so the line matches what enforce-test-lint-gate.sh compares
# against (os.path.realpath of the gitcommit --dir target), exactly.
SPEC_GUARD_MARK_PROJECT=$(realpath -- "$SPEC_GUARD_MARK_PROJECT" 2>/dev/null) || :
[ -z "$SPEC_GUARD_MARK_PROJECT" ] && exit 0
SPEC_GUARD_MARK_DIRNAME=$(realpath -- "$SPEC_GUARD_MARK_DIRNAME" 2>/dev/null) || :
[ "$SPEC_GUARD_MARK_DIRNAME" = "$SPEC_GUARD_MARK_PROJECT" ] || exit 0

# Mark on AI.md or SPEC.md directly - the two files spec-guard.sh gates on.
# Template-repo fallback: a project with neither AI.md nor SPEC.md at its root
# (e.g. climgr/{go,rust,android,docker,mgr} - the spec is a root-level *.md
# template file like APPLICATION.md/COMPOSEMGR.md/SCRIPT.md, never named
# AI.md/SPEC.md) marks on any such root-level *.md read instead, excluding the
# well-known non-spec meta/instruction filenames (including CLAUDE.md).
case "$SPEC_GUARD_MARK_BASENAME" in
  AI.md | SPEC.md) ;;
  README.md)
    # Last-resort substitute: only counts when there is truly nothing else
    # at the project root that could serve as a spec - no AI.md/SPEC.md,
    # and no other non-meta root-level *.md file either. This is the
    # common shape of a minimal deployment repo (e.g. a composemgr/*
    # app repo, which ships only README.md + LICENSE.md) - without this,
    # such a repo could never satisfy enforce-test-lint-gate.sh's
    # spec-collection check at all, no matter what was read, permanently
    # forcing TEST_LINT_GATE_OVERRIDE=1 on every commit. A repo that also
    # has a genuine other spec file (APPLICATION.md, COMPOSEMGR.md, ...)
    # still requires reading that file - README.md never substitutes for it.
    [ "$SPEC_GUARD_MARK_DIRNAME" = "$SPEC_GUARD_MARK_PROJECT" ] || exit 0
    [ ! -f "$SPEC_GUARD_MARK_PROJECT/AI.md" ] || exit 0
    [ ! -f "$SPEC_GUARD_MARK_PROJECT/SPEC.md" ] || exit 0
    for SPEC_GUARD_MARK_CANDIDATE in "$SPEC_GUARD_MARK_PROJECT"/*.md; do
      [ -e "$SPEC_GUARD_MARK_CANDIDATE" ] || continue
      case "${SPEC_GUARD_MARK_CANDIDATE##*/}" in
        README.md | LICENSE.md | AGENTS.md | AGENTS.override.md | CLAUDE.md | IDEA.md | TODO.AI.md | TODO.md | PLAN.AI.md | PLAN.md) ;;
        *) exit 0 ;;
      esac
    done
    ;;
  LICENSE.md | AGENTS.md | AGENTS.override.md | CLAUDE.md | IDEA.md | TODO.AI.md | TODO.md | PLAN.AI.md | PLAN.md)
    exit 0
    ;;
  *.md)
    [ "$SPEC_GUARD_MARK_DIRNAME" = "$SPEC_GUARD_MARK_PROJECT" ] || exit 0
    [ ! -f "$SPEC_GUARD_MARK_PROJECT/AI.md" ] || exit 0
    [ ! -f "$SPEC_GUARD_MARK_PROJECT/SPEC.md" ] || exit 0
    ;;
  *) exit 0 ;;
esac

spec_guard_record_project "$SPEC_GUARD_MARK_PROJECT" "$SPEC_GUARD_MARK_AGENT_ID" 1 "$SPEC_GUARD_MARK_PROJECT" project

exit 0
