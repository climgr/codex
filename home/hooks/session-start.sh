#!/usr/bin/env bash
# shellcheck shell=bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
##@Version           :  202612281108-git
# @@Author           :  Jason Hempstead
# @@Contact          :  git-admin@casjaysdev.pro
# @@License          :  WTFPL
# @@ReadME           :  session-start.sh --help
# @@Copyright        :  Copyright: (c) 2026 Jason Hempstead, Casjays Developments
# @@Created          :  Friday, May 16, 2026 00:00 EDT
# @@File             :  session-start.sh
# @@Description      :  SessionStart hook: inject project-dir context to anchor every session
# @@Changelog        :  Drain stdin and fail open (exit 0) when python3 is missing instead of surfacing a hook error under set -e.
# @@TODO             :
# @@Other            :  No VCS commands are run to resolve a project or umbrella directory
# @@Changelog        :  Inject non-repository umbrella AI.md context and resolve repo roots without running VCS commands.
# @@Resource         :
# - - - - - - - - - - - - - - - - - - - - - - - - -
# shellcheck disable=SC2034
VERSION="202612281108-git"
# - - - - - - - - - - - - - - - - - - - - - - - - -

set -euo pipefail

# Drain the payload so Codex never sees a broken pipe, and fail open
# (exit 0, no context) when the JSON emitter is missing — under set -e a
# missing python3 would otherwise surface as a hook error on every start.
cat >/dev/null || :
command -v python3 >/dev/null 2>&1 || exit 0

SESSION_START_SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=home/hooks/spec-guard-paths.sh
. "$SESSION_START_SCRIPT_DIR/spec-guard-paths.sh"

project=$(spec_guard_find_repo_root "$PWD") || project=$(realpath -- "$PWD" 2>/dev/null) || exit 0
SESSION_START_UMBRELLA=""
if [ -e "$project/.git" ]; then
  SESSION_START_UMBRELLA=$(spec_guard_find_parent_umbrella "$project") || SESSION_START_UMBRELLA=""
fi

has_agents=0
has_ai=0
has_spec=0
has_idea=0
has_claude=0
[ -f "$project/AGENTS.md" ] && has_agents=1
if [ -f "$project/AI.md" ] || [ -f "$project/.github/AI.md" ]; then
  has_ai=1
fi
[ -f "$project/SPEC.md" ] && has_spec=1
[ -f "$project/IDEA.md" ] && has_idea=1
[ -f "$project/CLAUDE.md" ] && has_claude=1

# These files are optional; inject context only for those present.
[ "$has_agents" -eq 1 ] || [ "$has_ai" -eq 1 ] || [ "$has_spec" -eq 1 ] || [ "$has_idea" -eq 1 ] || [ "$has_claude" -eq 1 ] || [ -n "$SESSION_START_UMBRELLA" ] || exit 0

LINES=("SESSION CONTEXT" "project_dir: ${project}")
if [ "$has_agents" -eq 1 ] || [ "$has_claude" -eq 1 ]; then
  instruction_files=()
  [ "$has_agents" -eq 1 ] && instruction_files+=("${project}/AGENTS.md")
  [ "$has_claude" -eq 1 ] && instruction_files+=("${project}/CLAUDE.md")
  LINES+=("Read the project's instruction files: ${instruction_files[*]}.")
fi
if [ "$has_ai" -eq 1 ] || [ "$has_spec" -eq 1 ] || [ "$has_idea" -eq 1 ]; then
  project_docs=()
  [ "$has_ai" -eq 1 ] && project_docs+=("AI.md")
  [ "$has_spec" -eq 1 ] && project_docs+=("SPEC.md")
  [ "$has_idea" -eq 1 ] && project_docs+=("IDEA.md")
  LINES+=("Project documentation present: ${project_docs[*]}. Consult the files relevant to this task; these files are optional.")
fi
if [ -n "$SESSION_START_UMBRELLA" ]; then
  SESSION_START_UMBRELLA_AI=$(spec_guard_ai_file "$SESSION_START_UMBRELLA") || SESSION_START_UMBRELLA_AI=""
  if [ -n "$SESSION_START_UMBRELLA_AI" ]; then
    LINES+=("Organization/user umbrella AI.md: ${SESSION_START_UMBRELLA_AI}. Reading it satisfies the spec-guard read requirement for this child repo; child AI.md/SPEC.md reads are not required by that hook. All other project, safety, test/lint, and commit rules still apply.")
  fi
elif [ ! -e "$project/.git" ]; then
  SESSION_START_UMBRELLA_AI=$(spec_guard_ai_file "$project") || SESSION_START_UMBRELLA_AI=""
  if [ -n "$SESSION_START_UMBRELLA_AI" ]; then
    LINES+=("Organization/user umbrella AI.md: ${SESSION_START_UMBRELLA_AI}. This directory is not a repository; run VCS commands only inside its child repositories.")
  fi
fi
if [ "$has_spec" -eq 1 ]; then
  if [ "$has_ai" -eq 1 ]; then
    LINES+=("SPEC.md overrides AI.md for any rule it addresses.")
  fi
fi
LINES+=("All writes must stay within ${project} unless the user explicitly names an external path.")

MSG=$(printf '%s\n' "${LINES[@]}")

python3 -c "
import json, sys
print(json.dumps({'hookSpecificOutput': {'hookEventName': 'SessionStart', 'additionalContext': sys.argv[1]}}))
" "$MSG"
