#!/usr/bin/env bash
# shellcheck shell=bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
##@Version           :  202612141939-git
# @@Author           :  Jason Hempstead
# @@Contact          :  git-admin@casjaysdev.pro
# @@License          :  WTFPL
# @@ReadME           :  test-lint-mark.sh --help
# @@Copyright        :  Copyright: (c) 2026 Jason Hempstead, Casjays Developments
# @@Created          :  Sunday, August 30, 2026 22:00 EDT
# @@File             :  test-lint-mark.sh
# @@Description      :  Records completed test/lint results from the runner and its PostToolUse fallback.
# @@Changelog        :  20261129: Record markdownlint CLI and markdownlint-cli2 lint results.
# @@Changelog        :  20261122: Recognize unittest commands accepted by the gate classifier.
# @@Changelog        :  20261213: Recognize additional test runners and language/infra linters as gate evidence.
# @@Changelog        :  20261213: Recognize wrapped gate commands and reject reader/printer mentions as marker evidence.
# @@Changelog        :  20261214: Ignore the runner's test-mode argument while checking for inert commands.
# @@Changelog        :  20261009: Let the runner record completion after the child command exits.
# @@TODO             :  None
# @@Other            :  The runner invokes this after observing the child exit status; PostToolUse also accepts its PASS sentinel when returned directly.
# @@Resource         :  AGENTS.md - Commit Workflow (Test gate, Lint gate), home/hooks/spec-guard-mark.sh
# @@Terminal App     :  no
# @@sudo/root        :  no
# @@Template         :  shell/bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
# shellcheck disable=SC1001,SC1003,SC2001,SC2003,SC2016,SC2031,SC2034,SC2090,SC2115,SC2120,SC2155,SC2199,SC2229,SC2317,SC2329
# - - - - - - - - - - - - - - - - - - - - - - - - -
VERSION="202612281230-git"
# - - - - - - - - - - - - - - - - - - - - - - - - -
set -euo pipefail

TEST_LINT_MARK_SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=home/hooks/spec-guard-paths.sh
. "$TEST_LINT_MARK_SCRIPT_DIR/spec-guard-paths.sh"

# Fail open when jq is missing — a broken hook must never crash the tool run
if ! command -v jq >/dev/null 2>&1; then
  printf 'test-lint-mark.sh: jq not found — test/lint mark disabled\n' >&2
  exit 0
fi

# $(cat) is required here — hook stdin is a socket; $(</dev/stdin) re-opens it and fails with ENXIO
TEST_LINT_MARK_INPUT="$(cat)"

# Fail open on an empty, malformed, or non-object payload. Without this, jq
# exits 4/5 and `set -e` propagates that code, which Codex surfaces as a
# "hook error" instead of the silent no-op Part 6 requires on a parse failure.
if ! printf '%s' "$TEST_LINT_MARK_INPUT" | jq -e 'type == "object"' >/dev/null 2>&1; then
  exit 0
fi

TEST_LINT_MARK_TOOL=$(printf '%s' "$TEST_LINT_MARK_INPUT" | jq -r 'try (.tool_name) catch "" // ""')
[ "$TEST_LINT_MARK_TOOL" = "Bash" ] || exit 0

TEST_LINT_MARK_CMD=$(printf '%s' "$TEST_LINT_MARK_INPUT" | jq -r 'try (.tool_input.command) catch "" // ""')
TEST_LINT_MARK_CWD=$(printf '%s' "$TEST_LINT_MARK_INPUT" | jq -r 'try (.cwd) catch "" // ""')
TEST_LINT_MARK_SESSION_ID=$(printf '%s' "$TEST_LINT_MARK_INPUT" | jq -r 'try (.session_id) catch "" // ""')
TEST_LINT_MARK_RESPONSE=$(printf '%s' "$TEST_LINT_MARK_INPUT" | jq -r '
  def response_text:
    if type == "string" then .
    elif type == "array" then map(response_text) | join("\n")
    elif type == "object" then
      [(.text? // empty), (.stdout? // empty), (.output? // empty),
       (.content? // empty), (.result? // empty)]
      | map(response_text) | join("\n")
    else "" end;
  try (.tool_response | response_text) catch ""
')
[ -z "$TEST_LINT_MARK_CMD" ] && exit 0
[ -z "$TEST_LINT_MARK_SESSION_ID" ] && exit 0

# Wrapped commands count only when no reader/printer appears before the gate
# command in its shell segment. The runner classifier is the primary check;
# this also validates PostToolUse completion sentinels.
__test_lint_mark_matches() {
  local re="$1" cmd="$2" seg hit off before word syntax_flag shell_seen runner_seen
  while IFS= read -r seg; do
    seg="${seg#"${seg%%[![:space:]]*}"}"
    [ -z "$seg" ] && continue
    hit="$(printf '%s' "$seg" | grep -boE -m1 -- "$re" | head -n1)" || true
    [ -z "$hit" ] && continue
    off="${hit%%:*}"
    before="${seg:0:off}"
    syntax_flag=0
    shell_seen=0
    runner_seen=0
    for word in $before; do
      word="${word//[\"\']/}"
      word="${word##*/}"
      if [ "$word" = "test-lint-run.sh" ]; then
        runner_seen=1
        continue
      fi
      if [ "$word" = "test" ] && [ "$runner_seen" = "1" ]; then
        runner_seen=0
        continue
      fi
      case "$word" in
        echo | printf | cat | grep | egrep | fgrep | rg | less | more | head | tail | sed | awk | man | which | type | whereis | ls | find | jq | wc | diff | git) continue 2 ;;
        shellcheck | shfmt | chmod | chown | stat | file | cp | mv | rm | touch | vim | vi | nano | bat | realpath | dirname | basename | readlink | test | \[) continue 2 ;;
        -n) syntax_flag=1 ;;
        bash | sh | zsh | dash | ksh) shell_seen=1 ;;
      esac
    done
    # `bash -n tests/test.sh` checks syntax; it does not run the script.
    [ "$syntax_flag" = "1" ] && [ "$shell_seen" = "1" ] && continue
    return 0
  done < <(printf '%s\n' "$cmd" | sed -E 's/(&&|\|\||;|\|)/\n/g')
  return 1
}

TEST_LINT_MARK_MAKE_OPTS='([[:space:]]+(-[CfjIoW][[:space:]]*[^[:space:]]+|-[A-Za-z]+|--[A-Za-z][A-Za-z-]*(=[^[:space:]]+)?|[A-Za-z0-9_]+=[^[:space:]]+))*'
TEST_LINT_MARK_GO_OPTS='([[:space:]]+-C[=[:space:]][^[:space:]]+)?'
TEST_LINT_MARK_CARGO_OPTS='([[:space:]]+(\+[^[:space:]]+|-[A-Za-z-]+(=[^[:space:]]+)?))*'

# The runner calls this after the child command exits successfully. The same
# exact sentinel is also accepted from PostToolUse when the completed command
# result is returned directly. Never infer success from generic tool output.
TEST_LINT_MARK_RESULT=$(printf '%s\n' "$TEST_LINT_MARK_RESPONSE" | sed -n '1p')
case "$TEST_LINT_MARK_RESULT" in
  CODEX_TEST_LINT_GATE_V1:PASS:test) TEST_LINT_MARK_RESULT_KIND="test" ;;
  CODEX_TEST_LINT_GATE_V1:PASS:lint) TEST_LINT_MARK_RESULT_KIND="lint" ;;
  CODEX_TEST_LINT_GATE_V1:PASS:both) TEST_LINT_MARK_RESULT_KIND="both" ;;
  *) exit 0 ;;
esac
printf '%s' "$TEST_LINT_MARK_CMD" |
  grep -qE -- "test-lint-run\\.sh\"?[[:space:]]+${TEST_LINT_MARK_RESULT_KIND}[[:space:]]+--" ||
  exit 0

TEST_LINT_MARK_IS_TEST=0
TEST_LINT_MARK_IS_LINT=0
TEST_LINT_MARK_IS_BASHN=0
TEST_LINT_MARK_TEST_RE="\bmake${TEST_LINT_MARK_MAKE_OPTS}[[:space:]]+test\b|\bgo${TEST_LINT_MARK_GO_OPTS}[[:space:]]+test\b|\bjq[[:space:]]+empty\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bcargo${TEST_LINT_MARK_CARGO_OPTS}[[:space:]]+test\b|\bpytest\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bnpm[[:space:]]+(run[[:space:]]+)?test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bmake${TEST_LINT_MARK_MAKE_OPTS}[[:space:]]+check\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bpython3?[[:space:]]+-m[[:space:]]+unittest\b"
# Blood has its own test/lint/check commands.
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\\bblood[[:space:]]+test\\b"
# Must stay in sync with enforce-test-lint-gate.sh's TEST_CMD_RE.
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bgradle[[:space:]]+test\b|\./gradlew[[:space:]]+test\b|\bmvn[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\brspec\b|\bbundle[[:space:]]+exec[[:space:]]+rspec\b|\brake[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bphpunit\b|\bcomposer[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bswift[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bflutter[[:space:]]+test\b|\bdart[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bctest\b|\bdotnet[[:space:]]+test\b|\bmix[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\b(yarn|pnpm|bun)[[:space:]]+(run[[:space:]]+)?test\b|\b(jest|vitest|mocha)\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bplaywright[[:space:]]+test\b|\bcypress[[:space:]]+run\b|\bdeno[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\b(tox|nox)\b|\bpython3?[[:space:]]+-m[[:space:]]+(pytest|unittest)\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bmvnw?([[:space:]]+[^[:space:]]+)*[[:space:]]+(test|verify)\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\b(gradle|gradlew|\./gradlew)([[:space:]]+(clean|-[^[:space:]]+))*[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bsbt[[:space:]]+test\b|\blein[[:space:]]+test\b|\bmeson[[:space:]]+test\b|\bbazel[[:space:]]+test\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\bxcodebuild\b[^|;&]*\btest\b|\b(ginkgo|bats|busted)\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|\b(gotestsum|go-workflow|rust-workflow)\b"
# Project test scripts count as tests when invoked, but not when syntax-checked.
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|(^|[[:space:]'\"=])([^[:space:]'\"|;&]*/)?tests?/([A-Za-z0-9_.@-]+/)*(run_tests?|docker|incus|virt|e2e|e2e[-_][A-Za-z0-9_-]+|[A-Za-z0-9_-]*test[A-Za-z0-9_-]*)\\.sh\\b"
TEST_LINT_MARK_TEST_RE="${TEST_LINT_MARK_TEST_RE}|(^|[[:space:]'\"=])([^[:space:]'\"|;&]*/)?scripts?/([A-Za-z0-9_.@-]+/)*[A-Za-z0-9_-]*test[A-Za-z0-9_-]*\\.sh\\b|(^|[[:space:]'\"=])(\\./)?(run_)?tests?\\.sh\\b"
__test_lint_mark_matches "$TEST_LINT_MARK_TEST_RE" "$TEST_LINT_MARK_CMD" &&
  TEST_LINT_MARK_IS_TEST=1
__test_lint_mark_matches '\b(bash|sh)[[:space:]]+-n\b' "$TEST_LINT_MARK_CMD" &&
  TEST_LINT_MARK_IS_BASHN=1
# Lint gates: direct ShellCheck (scripts), Makefile lint targets, containerized golangci-lint/Go vet
# (Go), Clippy (Rust), `npm run lint` / `npx eslint` (Node/TS), and
# `ruff check` / `ruff format --check` (python_conventions.md's
# Python gate), `make check` (climgr/android's APPLICATION.md gate —
# compile + ktlint/detekt lint + JVM unit tests in one Docker-run command;
# ktlint/detekt are never invoked directly on the host, so there is no
# separate bare-tool pattern to match), and the packaging-type per-format
# linters (project_type_conventions.md's Format matrix). Must stay in sync
# with enforce-test-lint-gate.sh's LINT_CMD_RE.
TEST_LINT_MARK_LINT_RE="\\bshellcheck\\b|\\bgolangci-lint[[:space:]]+run\\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\\bblood[[:space:]]+(lint|check)\\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\\bgo${TEST_LINT_MARK_GO_OPTS}[[:space:]]+vet\\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\\bcargo${TEST_LINT_MARK_CARGO_OPTS}[[:space:]]+clippy\\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bnpm[[:space:]]+run[[:space:]]+lint\b|\bnpx[[:space:]]+eslint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bruff[[:space:]]+check\b|\bruff[[:space:]]+format[[:space:]]+--check\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bmake${TEST_LINT_MARK_MAKE_OPTS}[[:space:]]+check\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\b(make|gmake)${TEST_LINT_MARK_MAKE_OPTS}[[:space:]]+lint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bmarkdownlint(-cli2)?\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\btaplo[[:space:]]+lint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\blintian\b|\brpmlint\b|\bnamcap\b|\bapkbuild-lint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bbrew[[:space:]]+(audit|style)\b|\bsnapcraft[[:space:]]+lint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bflatpak-builder-lint\b|\bappimagelint\b|\bnix[[:space:]]+flake[[:space:]]+check\b|\bstatix\b"
# Kotlin/Gradle, Java/Maven, Ruby, PHP, Swift, Dart/Flutter, C/C++,
# .NET, Elixir — must stay in sync with enforce-test-lint-gate.sh's
# LINT_CMD_RE, and each has its own ~/.codex/memory/{lang}_conventions.md.
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bgradle[[:space:]]+(lint|ktlintCheck|detekt)\b|\./gradlew[[:space:]]+(lint|ktlintCheck|detekt)\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bmvn[[:space:]]+checkstyle:check\b|\bmvn[[:space:]]+spotbugs:check\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\brubocop\b|\bphpcs\b|\bphp-cs-fixer\b|\bphpstan\b|\bswiftlint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bflutter[[:space:]]+analyze\b|\bdart[[:space:]]+analyze\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bclang-tidy\b|\bcppcheck\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bdotnet[[:space:]]+format[[:space:]]+--verify-no-changes\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bmix[[:space:]]+credo\b|\bmix[[:space:]]+format[[:space:]]+--check-formatted\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\beslint\b|\bprettier\b[^|;&]*--check\b|\btsc\b[^|;&]*--noEmit\b|\bbiome[[:space:]]+(check|lint|ci)\b|\boxlint\b|\bstylelint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\b(yarn|pnpm|bun)[[:space:]]+(run[[:space:]]+)?lint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bmypy\b|\bpyright\b|\bflake8\b|\bpylint\b|\bblack\b[^|;&]*--check\b|\bisort\b[^|;&]*--check(-only)?\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\brevive\b|\bgolint\b|\berrcheck\b|\bgosec\b|\bgofumpt[[:space:]]+-l\b|\bgoimports[[:space:]]+-l\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bhadolint\b|\byamllint\b|\bactionlint\b|\bbashate\b|\bansible-lint\b|\btflint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bterraform[[:space:]]+(validate|fmt[[:space:]]+-check)\b|\bbuf[[:space:]]+lint\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bsqlfluff[[:space:]]+lint\b|\bluacheck\b|\bstylua\b[^|;&]*--check\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\breek\b|\bswiftformat\b[^|;&]*--lint\b|\bclang-format\b[^|;&]*--dry-run\b"
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|\bdart[[:space:]]+format\b[^|;&]*--(output=none|set-exit-if-changed)\b|\bmix[[:space:]]+dialyzer\b"
# Project lint scripts count as lint when invoked through the project gate.
TEST_LINT_MARK_LINT_RE="${TEST_LINT_MARK_LINT_RE}|(^|[[:space:]'\"=])([^[:space:]'\"|;&]*/)?(tests?|scripts?)/([A-Za-z0-9_.@-]+/)*[A-Za-z0-9_-]*lint[A-Za-z0-9_-]*\\.sh\\b|(^|[[:space:]'\"=])(\\./)?lint\\.sh\\b"
__test_lint_mark_matches "$TEST_LINT_MARK_LINT_RE" "$TEST_LINT_MARK_CMD" &&
  TEST_LINT_MARK_IS_LINT=1

[ "$TEST_LINT_MARK_IS_TEST" = "1" ] || [ "$TEST_LINT_MARK_IS_BASHN" = "1" ] || [ "$TEST_LINT_MARK_IS_LINT" = "1" ] || exit 0

TEST_LINT_MARK_PROJECT=$(spec_guard_find_repo_root "${TEST_LINT_MARK_CWD:-.}" 2>/dev/null) ||
  TEST_LINT_MARK_PROJECT="${TEST_LINT_MARK_CWD:-.}"
[ -z "$TEST_LINT_MARK_PROJECT" ] && exit 0
# Normalize the same way enforce-test-lint-gate.sh's reader normalizes its
# --dir lookup key (Python os.path.realpath) — without this, a marker
# written under a symlinked/un-normalized path never matches the reader's
# realpath'd key and the gate falsely reports the test/lint gate as unrun.
TEST_LINT_MARK_PROJECT=$(realpath -- "$TEST_LINT_MARK_PROJECT" 2>/dev/null) || :

# Go, Rust and Blood template Makefiles run lint checks inside `make test`.
if [ "$TEST_LINT_MARK_IS_TEST" = "1" ] &&
  printf '%s\n' "$TEST_LINT_MARK_CMD" | grep -qE -- "\\b(make|gmake)${TEST_LINT_MARK_MAKE_OPTS}[[:space:]]+test\\b"; then
  for TEST_LINT_MARK_MANIFEST in go.mod Cargo.toml package.blood workspace.blood; do
    if [ -f "$TEST_LINT_MARK_PROJECT/$TEST_LINT_MARK_MANIFEST" ]; then
      TEST_LINT_MARK_IS_LINT=1
      break
    fi
  done
fi

# `bash -n` only satisfies the test gate for script-collection projects
# (home/AGENTS.md's Test gate line) — a project with a real test runner
# (project_type_conventions.md's authoritative manifest set) must not have
# its test gate satisfied by syntax-checking an unrelated script. Must stay
# in sync with enforce-test-lint-gate.sh's MANIFESTS tuple.
if [ "$TEST_LINT_MARK_IS_BASHN" = "1" ] && [ "$TEST_LINT_MARK_IS_TEST" != "1" ]; then
  TEST_LINT_MARK_IS_SCRIPT_COLLECTION=1
  for TEST_LINT_MARK_MANIFEST in \
    go.mod Cargo.toml package.blood workspace.blood package.json pyproject.toml \
    build.gradle build.gradle.kts pom.xml \
    Gemfile composer.json Package.swift pubspec.yaml \
    CMakeLists.txt mix.exs; do
    [ -f "$TEST_LINT_MARK_PROJECT/$TEST_LINT_MARK_MANIFEST" ] && TEST_LINT_MARK_IS_SCRIPT_COLLECTION=0 && break
  done
  if [ "$TEST_LINT_MARK_IS_SCRIPT_COLLECTION" = "1" ] &&
    compgen -G "$TEST_LINT_MARK_PROJECT/*.csproj" >/dev/null 2>&1; then
    TEST_LINT_MARK_IS_SCRIPT_COLLECTION=0
  fi
  if [ "$TEST_LINT_MARK_IS_SCRIPT_COLLECTION" = "1" ] &&
    compgen -G "$TEST_LINT_MARK_PROJECT/*.sln" >/dev/null 2>&1; then
    TEST_LINT_MARK_IS_SCRIPT_COLLECTION=0
  fi
  if [ "$TEST_LINT_MARK_IS_SCRIPT_COLLECTION" = "1" ]; then
    TEST_LINT_MARK_IS_TEST=1
  fi
fi
[ "$TEST_LINT_MARK_IS_TEST" = "1" ] || [ "$TEST_LINT_MARK_IS_LINT" = "1" ] || exit 0
if [ "$TEST_LINT_MARK_RESULT_KIND" = "test" ] && [ "$TEST_LINT_MARK_IS_TEST" != "1" ]; then
  exit 0
fi
if [ "$TEST_LINT_MARK_RESULT_KIND" = "lint" ] && [ "$TEST_LINT_MARK_IS_LINT" != "1" ]; then
  exit 0
fi
if [ "$TEST_LINT_MARK_RESULT_KIND" = "both" ] &&
  { [ "$TEST_LINT_MARK_IS_TEST" != "1" ] || [ "$TEST_LINT_MARK_IS_LINT" != "1" ]; }; then
  exit 0
fi
[ "$TEST_LINT_MARK_IS_TEST" = "1" ] || [ "$TEST_LINT_MARK_IS_LINT" = "1" ] || exit 0

# This marker must be a deterministic, reconstructable path so
# enforce-test-lint-gate.sh's reader can look it up again by session_id
# alone. session_id serves as the uniqueness key here. The namespace is
# codex-hooks, not a repo name — these hooks deploy to ~/.codex/hooks
# and run for every project's session, not just this one.
TEST_LINT_MARK_DIR="${TMPDIR:-/tmp}/codex-hooks/test-lint-guard/${TEST_LINT_MARK_SESSION_ID}"
mkdir -p "$TEST_LINT_MARK_DIR"
chmod 700 "${TMPDIR:-/tmp}/codex-hooks/test-lint-guard" "$TEST_LINT_MARK_DIR" 2>/dev/null || true

# Prune marker dirs older than 1 day — scoped only to this tool's own temp namespace
find "${TMPDIR:-/tmp}/codex-hooks/test-lint-guard" -maxdepth 1 -type d -mtime +1 -exec rm -rf -- {} + 2>/dev/null || true

if [ "$TEST_LINT_MARK_IS_TEST" = "1" ]; then
  TEST_LINT_MARK_TEST_MARKER="$TEST_LINT_MARK_DIR/test"
  grep -qxF -- "$TEST_LINT_MARK_PROJECT" "$TEST_LINT_MARK_TEST_MARKER" 2>/dev/null ||
    printf '%s\n' "$TEST_LINT_MARK_PROJECT" >>"$TEST_LINT_MARK_TEST_MARKER"
fi

if [ "$TEST_LINT_MARK_IS_LINT" = "1" ]; then
  TEST_LINT_MARK_LINT_MARKER="$TEST_LINT_MARK_DIR/lint"
  grep -qxF -- "$TEST_LINT_MARK_PROJECT" "$TEST_LINT_MARK_LINT_MARKER" 2>/dev/null ||
    printf '%s\n' "$TEST_LINT_MARK_PROJECT" >>"$TEST_LINT_MARK_LINT_MARKER"
fi

exit 0
