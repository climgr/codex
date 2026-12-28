#!/usr/bin/env bash
# shellcheck shell=bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
##@Version           :  202612281200-git
# @@Author           :  Jason Hempstead
# @@Contact          :  git-admin@casjaysdev.pro
# @@License          :  WTFPL
# @@ReadME           :  spec-guard-paths.sh --help
# @@Copyright        :  Copyright: (c) 2026 Jason Hempstead, Casjays Developments
# @@Created          :  Monday, December 28, 2026 00:00 EST
# @@File             :  spec-guard-paths.sh
# @@Description      :  Resolve repository and umbrella spec paths without running VCS commands
# @@Changelog        :  20261228: Resolve repository roots and umbrella AI.md fingerprints without VCS commands.
# @@TODO             :
# @@Other            :  Sourced by spec-guard and session-context hooks
# @@Resource         :  ~/.codex/memory/project_conventions.md
# - - - - - - - - - - - - - - - - - - - - - - - - -
# shellcheck disable=SC2034
VERSION="202612281200-git"
# - - - - - - - - - - - - - - - - - - - - - - - - -

spec_guard_find_repo_root() {
  local SPEC_GUARD_PATH="$1"
  local SPEC_GUARD_DIR

  if [ -d "$SPEC_GUARD_PATH" ]; then
    SPEC_GUARD_DIR="$SPEC_GUARD_PATH"
  else
    SPEC_GUARD_DIR="${SPEC_GUARD_PATH%/*}"
  fi
  [ -n "$SPEC_GUARD_DIR" ] || SPEC_GUARD_DIR="/"

  while [ ! -d "$SPEC_GUARD_DIR" ] && [ "$SPEC_GUARD_DIR" != "/" ]; do
    SPEC_GUARD_DIR="${SPEC_GUARD_DIR%/*}"
    [ -n "$SPEC_GUARD_DIR" ] || SPEC_GUARD_DIR="/"
  done
  SPEC_GUARD_DIR=$(realpath -- "$SPEC_GUARD_DIR" 2>/dev/null) || return 1

  while :; do
    if [ -e "$SPEC_GUARD_DIR/.git" ]; then
      printf '%s\n' "$SPEC_GUARD_DIR"
      return 0
    fi
    [ "$SPEC_GUARD_DIR" = "/" ] && return 1
    SPEC_GUARD_DIR="${SPEC_GUARD_DIR%/*}"
    [ -n "$SPEC_GUARD_DIR" ] || SPEC_GUARD_DIR="/"
  done
}

spec_guard_find_parent_umbrella() {
  local SPEC_GUARD_REPO_ROOT="$1"
  local SPEC_GUARD_PARENT="${SPEC_GUARD_REPO_ROOT%/*}"
  [ -n "$SPEC_GUARD_PARENT" ] || SPEC_GUARD_PARENT="/"
  [ "$SPEC_GUARD_PARENT" != "$SPEC_GUARD_REPO_ROOT" ] || return 1
  [ ! -e "$SPEC_GUARD_PARENT/.git" ] || return 1
  [ -f "$SPEC_GUARD_PARENT/.github/AI.md" ] || [ -f "$SPEC_GUARD_PARENT/AI.md" ] || return 1
  realpath -- "$SPEC_GUARD_PARENT" 2>/dev/null
}

spec_guard_ai_file() {
  local SPEC_GUARD_ROOT="$1"
  if [ -f "$SPEC_GUARD_ROOT/.github/AI.md" ]; then
    printf '%s\n' "$SPEC_GUARD_ROOT/.github/AI.md"
  elif [ -f "$SPEC_GUARD_ROOT/AI.md" ]; then
    printf '%s\n' "$SPEC_GUARD_ROOT/AI.md"
  else
    return 1
  fi
}

spec_guard_fingerprint() {
  local SPEC_GUARD_ROOT="$1"
  local SPEC_GUARD_MODE="${2:-project}"
  local SPEC_GUARD_AI_FILE
  local SPEC_GUARD_SPEC
  local -a SPEC_GUARD_FILES=()

  if [ "$SPEC_GUARD_MODE" = "umbrella" ]; then
    SPEC_GUARD_AI_FILE=$(spec_guard_ai_file "$SPEC_GUARD_ROOT") || return 1
    SPEC_GUARD_FILES+=("$SPEC_GUARD_AI_FILE")
  else
    for SPEC_GUARD_SPEC in AI.md SPEC.md; do
      if [ -f "$SPEC_GUARD_ROOT/$SPEC_GUARD_SPEC" ]; then
        SPEC_GUARD_FILES+=("$SPEC_GUARD_ROOT/$SPEC_GUARD_SPEC")
      fi
    done
  fi

  [ "${#SPEC_GUARD_FILES[@]}" -gt 0 ] || return 1
  cat -- "${SPEC_GUARD_FILES[@]}" 2>/dev/null | sha256sum | cut -d' ' -f1
}
