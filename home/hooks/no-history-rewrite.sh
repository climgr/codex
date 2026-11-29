#!/usr/bin/env bash
# shellcheck shell=bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
##@Version           :  202611261039-git
# @@Author           :  Jason Hempstead
# @@Contact          :  git-admin@casjaysdev.pro
# @@License          :  WTFPL
# @@ReadME           :  no-history-rewrite.sh --help
# @@Copyright        :  Copyright: (c) 2026 Jason Hempstead, Casjays Developments
# @@Created          :  Sunday, August 30, 2026 16:00 EDT
# @@File             :  no-history-rewrite.sh
# @@Description      :  PreToolUse hook: blocks destructive/history-rewriting git ops, except explicit repository-scoped deletion of one remote branch.
# @@Changelog        :  20261122: Allow explicit git -C remote branch deletion only.
# @@TODO             :  None
# @@Other            :  git rebase --abort/--continue/--skip are exempt — they resolve an already-started rebase rather than starting a new history rewrite.
# @@Resource         :  local_system_zone.md - explicit remote-delete exception
# @@Terminal App     :  no
# @@sudo/root        :  no
# @@Template         :  shell/bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
# shellcheck disable=SC1001,SC1003,SC2001,SC2003,SC2016,SC2031,SC2034,SC2090,SC2115,SC2120,SC2155,SC2199,SC2229,SC2317,SC2329
# - - - - - - - - - - - - - - - - - - - - - - - - -
VERSION="202611261039-git"
# - - - - - - - - - - - - - - - - - - - - - - - - -
set -euo pipefail

# A broken hook must fail OPEN (exit 0) so it never silently blocks every Bash call.
if ! command -v python3 >/dev/null 2>&1; then
  printf 'no-history-rewrite.sh: required command not found: python3 (hook disabled, failing open)\n' >&2
  exit 0
fi

NO_HISTORY_REWRITE_INPUT="$(cat)"

NO_HISTORY_REWRITE_INPUT_TMPFILE="$(mktemp)"
trap 'rm -f "$NO_HISTORY_REWRITE_INPUT_TMPFILE"' EXIT
printf '%s' "$NO_HISTORY_REWRITE_INPUT" > "$NO_HISTORY_REWRITE_INPUT_TMPFILE"

python3 - "$NO_HISTORY_REWRITE_INPUT_TMPFILE" <<'PYEOF'
import json
import os
import re
import shlex
import sys


def split_shell_commands(text):
    operators = ("&&", "||", "\n", ";", "|", "&")
    parts, start, quote, escaped, comment, i = [], 0, None, False, False, 0
    while i < len(text):
        char = text[i]
        if comment:
            if char == "\n":
                parts.append(text[start:i])
                start, comment = i + 1, False
            i += 1
            continue
        if escaped:
            escaped = False
            i += 1
            continue
        if quote:
            if quote == '"' and char == "\\":
                escaped = True
            elif char == quote:
                quote = None
            i += 1
            continue
        if char == "\\":
            escaped = True
            i += 1
            continue
        if char in ("'", '"'):
            quote = char
            i += 1
            continue
        if char == "#" and (i == 0 or text[i - 1].isspace() or text[i - 1] in ";&|"):
            comment = True
            i += 1
            continue
        operator = next((op for op in operators if text.startswith(op, i)), None)
        if operator:
            parts.append(text[start:i])
            i += len(operator)
            start = i
            continue
        i += 1
    parts.append(text[start:])
    return expand_shell_commands(parts)


def expand_shell_commands(parts):
    shells = {"bash", "sh", "zsh", "dash", "ksh", "mksh", "ash", "fish"}
    expanded = []
    pending = list(parts)
    while pending:
        part = pending.pop(0)
        try:
            tokens = shlex.split(part, comments=True)
        except ValueError:
            expanded.append(part)
            continue
        index = 0
        while index < len(tokens):
            name = os.path.basename(tokens[index].lstrip("\\"))
            if name in shells:
                break
            if name in ("command", "builtin", "exec", "nohup", "time"):
                if name == "command" and index + 1 < len(tokens) \
                        and tokens[index + 1] in ("-v", "-V"):
                    index = len(tokens)
                    break
                index += 1
                if index < len(tokens) and tokens[index] == "--":
                    index += 1
                continue
            if name == "env":
                index += 1
                while index < len(tokens):
                    token = tokens[index]
                    if token == "--":
                        index += 1
                        break
                    if token in ("-u", "--unset", "-C", "--chdir"):
                        index += 2
                    elif token.startswith("-") or re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", token):
                        index += 1
                    else:
                        break
                continue
            if name in ("sudo", "doas"):
                index += 1
                value_options = {"-u", "--user", "-g", "--group", "-h", "--host",
                                 "-p", "--prompt", "-C", "--close-from", "-r", "--role",
                                 "-t", "--type"}
                while index < len(tokens):
                    token = tokens[index]
                    if token in value_options:
                        index += 2
                    elif token.startswith("--") and "=" in token:
                        index += 1
                    elif token.startswith("-") or re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", token):
                        index += 1
                    else:
                        break
                continue
            if re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", tokens[index]):
                index += 1
                continue
            index = len(tokens)
            break
        if index >= len(tokens) or os.path.basename(tokens[index].lstrip("\\")) not in shells:
            expanded.append(part)
            continue
        script = None
        for option_index, token in enumerate(tokens[index + 1:], index + 1):
            if token in ("-c", "--command") and option_index + 1 < len(tokens):
                script = tokens[option_index + 1]
                break
            if token.startswith("--command="):
                script = token.split("=", 1)[1]
                break
            if token.startswith("-") and not token.startswith("--") and "c" in token[1:] \
                    and option_index + 1 < len(tokens):
                script = tokens[option_index + 1]
                break
        if script is None:
            expanded.append(part)
        else:
            pending[0:0] = split_shell_commands(script)
    return expanded


with open(sys.argv[1], "r", encoding="utf-8", errors="replace") as _f:
    raw = _f.read()
try:
    payload = json.loads(raw, strict=False)
except Exception:
    sys.exit(0)

# A JSON scalar or array parses cleanly but has no .get(), so the block
# below would raise AttributeError and exit non-zero. Part 6 requires a
# hook to fail open on any unusable payload, never to surface an error.
if not isinstance(payload, dict):
    sys.exit(0)

# Same reasoning one level down: normalise a non-object tool_input /
# tool_response to an empty dict so every downstream .get() chain below
# stays safe without each call site needing its own type check.
for _field in ("tool_input", "tool_response"):
    if _field in payload and not isinstance(payload[_field], dict):
        payload[_field] = {}

# Every field below is documented as a string but arrives as arbitrary JSON.
# A list `command` or a numeric `cwd` reaches a str-only call (.split(),
# .startswith(), os.path.*) and raises TypeError -> exit 1, which Codex
# reports as a hook error on an ordinary tool call. Drop any non-string value
# so the hook no-ops on it instead, per Part 6's "Fail open, always".
for _obj in (payload, payload.get("tool_input") or {}, payload.get("tool_response") or {}):
    for _key in ("command", "file_path", "cwd", "session_id", "transcript_path",
                 "content", "new_string", "old_string", "pattern", "path",
                 "agent_type", "last_assistant_message"):
        if _key in _obj and not isinstance(_obj[_key], str):
            _obj[_key] = ""

if payload.get("tool_name", "") != "Bash":
    sys.exit(0)

cmd = payload.get("tool_input", {}).get("command", "")
if not cmd:
    sys.exit(0)

HEREDOC_SHELLS = {"bash", "sh", "zsh", "dash", "ksh", "mksh", "ash"}
HEREDOC_CONTAINER_TOOLS = {"docker", "docker-compose", "podman", "podman-compose",
                           "kubectl", "incus", "lxc", "machinectl", "systemd-nspawn",
                           "vagrant", "multipass", "distrobox", "toolbox", "virsh",
                           "nsenter", "chroot"}


def strip_heredoc_bodies(text):
    # Non-shell heredoc bodies are data, not commands - drop them before scanning
    # so a cat/tee/python3 heredoc that merely MENTIONS a blocked command is not a
    # false positive. Bodies fed to a host shell (bash <<EOF) stay fully scanned;
    # container/VM-mediated shells (docker exec -i c bash <<EOF) are exempt - the
    # body runs inside the disposable guest. Fails open to the original text on
    # any parse error so scanning never silently weakens.
    try:
        out = []
        lines = text.split("\n")
        i = 0
        while i < len(lines):
            line = lines[i]
            out.append(line)
            delims = []
            # A pipe, command substitution, or backtick on the line can route
            # a "data" heredoc body into a shell downstream of a non-shell
            # head (e.g. `cat <<EOF | bash`) - never elide on such lines.
            risky_line = bool(re.search(r"\||\$\(|`", line))
            for m in re.finditer(r"(?<!<)<<(?!<)-?\s*(['\"]?)(\w+)\1", line):
                if risky_line:
                    continue
                head = {t.rsplit("/", 1)[-1].lstrip("\\") for t in line[: m.start()].split()}
                if head & HEREDOC_CONTAINER_TOOLS or not (head & HEREDOC_SHELLS):
                    delims.append(m.group(2))
            i += 1
            for delim in delims:
                while i < len(lines):
                    if lines[i].strip() == delim:
                        out.append(lines[i])
                        i += 1
                        break
                    i += 1
        return "\n".join(out)
    except Exception:
        return text


cmd = strip_heredoc_bodies(cmd)

# Cheap pre-filter: nothing resembling git/filter-repo anywhere -> allow.
if not re.search(r"\bgit\b|\bfilter-repo\b|\bfilter-branch\b", cmd):
    sys.exit(0)


def has_force_flag(tokens):
    for tok in tokens:
        if tok in ("-f", "--force"):
            return True
        if re.match(r"^-[a-zA-Z]*f[a-zA-Z]*$", tok):
            return True
    return False


def has_tag_delete_flag(tokens):
    # git tag has no -D form (only git branch does) — local_system_zone.md's
    # "Still hard" list names only `git tag -d`. Exact-flag
    # match only (-d/--delete), matching the branch-delete matcher's
    # precision — a combined-flag regex here would also false-match any
    # unrelated short flag that merely contains the letter d.
    for tok in tokens:
        if tok in ("-d", "--delete"):
            return True
    return False


# `git clean -fn`/`-f --dry-run` never deletes anything — it only lists what
# would be removed — so it carries none of the irreversible-data-loss risk
# AGENTS.md's Verification & Safety section gates on; exempting it here is a
# deliberate carve-out, not a gap in the "git clean -f* blocked everywhere"
# rule (AI.md's no-history-rewrite.sh row, AGENTS.md's Local System
# Management Zone "Still hard" list).
def is_dry_run(tokens):
    for tok in tokens:
        if tok in ("-n", "--dry-run"):
            return True
        if re.match(r"^-[a-zA-Z]*n[a-zA-Z]*$", tok):
            return True
    return False


GIT_GLOBAL_OPTS_WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path"}


def find_git_subcommand(rest):
    # First non-flag token, skipping the VALUE of any global option that
    # takes one (-C <path>, -c <k>=<v>, --git-dir <path>, etc.) so
    # `git -C /repo rebase` cannot hide its subcommand from the scan.
    i = 0
    while i < len(rest):
        tok = rest[i]
        if tok in GIT_GLOBAL_OPTS_WITH_VALUE:
            i += 2
            continue
        if tok.startswith("-"):
            i += 1
            continue
        return tok, i
    return None, -1


def is_explicit_remote_delete(clean_tokens, original_tokens):
    # Remote branch deletion is allowed only in this exact, repository-scoped form.
    if clean_tokens != original_tokens or len(clean_tokens) != 7:
        return False
    if clean_tokens[0] != "git" or clean_tokens[1] != "-C" or not clean_tokens[2]:
        return False
    if clean_tokens[3:5] != ["push", "--delete"]:
        return False
    remote, ref = clean_tokens[5:7]
    if not remote or remote.startswith("-") or not ref or ref.startswith("-"):
        return False
    if any(char in ref for char in ":*?["):
        return False
    if ref.startswith("refs/") and not ref.startswith("refs/heads/"):
        return False
    return True


def is_explicit_stash_drop(clean_tokens, original_tokens):
    # Stash deletion is allowed only for one explicitly selected entry in a named repo.
    if clean_tokens != original_tokens or len(clean_tokens) != 6:
        return False
    if clean_tokens[0] != "git" or clean_tokens[1] != "-C" or not clean_tokens[2]:
        return False
    if clean_tokens[3:5] != ["stash", "drop"]:
        return False
    return re.fullmatch(r"stash@\{[0-9]+\}", clean_tokens[5]) is not None


def violation(clean_tokens, original_tokens):
    # Expects argv of one sub-command with wrapper/env prefixes already stripped.
    if not clean_tokens:
        return None

    if clean_tokens[0] in ("filter-repo", "git-filter-repo"):
        return "filter-repo rewrites every commit in history"

    if clean_tokens[0] != "git":
        return None

    rest = clean_tokens[1:]
    sub, sub_idx = find_git_subcommand(rest)
    if sub is None:
        return None
    args = rest[sub_idx + 1:]
    pre = rest[:sub_idx]

    if sub == "clean":
        if has_force_flag(args) and not is_dry_run(args):
            return "git clean -f discards untracked files irreversibly"
        return None

    if sub == "rebase":
        if any(a in ("--abort", "--continue", "--skip") for a in args):
            return None
        return "git rebase rewrites commit history"

    if sub == "branch":
        for a in args:
            if a == "-D" or re.match(r"^-[a-zA-Z]*D[a-zA-Z]*$", a):
                if has_abs_c_dir(pre):
                    return None
                return "git branch -D force-deletes a branch, possibly losing unmerged commits"
        return None

    if sub == "tag":
        if has_tag_delete_flag(args):
            return "git tag -d deletes a tag pointer"
        return None

    if sub == "filter-branch":
        return "filter-branch rewrites every commit in history"

    if sub == "filter-repo":
        return "filter-repo rewrites every commit in history"

    if sub == "commit":
        if "--amend" in args:
            return "git commit --amend rewrites the previous commit"
        return None

    if sub == "stash":
        if not args:
            return None
        action = args[0]
        if action == "drop":
            if is_explicit_stash_drop(clean_tokens, original_tokens):
                return None
            return "stash deletion requires exactly `git -C <dir> stash drop stash@{n}`"
        if action in ("clear", "pop", "branch"):
            return f"git stash {action} can discard stashed work"
        return None

    if sub == "push":
        if any(a in ("--delete", "-d") for a in args):
            if is_explicit_remote_delete(clean_tokens, original_tokens):
                return None
            return "remote ref deletion requires exactly `git -C <dir> push --delete <remote> <branch>`"
        return None

    if sub == "update-ref":
        if args and args[0] == "-d":
            return "git update-ref -d discards a ref"
        return None

    if sub == "reflog":
        if args and args[0] == "expire":
            return "git reflog expire discards unreachable commit history"
        return None

    if sub == "gc":
        if any(a == "--prune" or a.startswith("--prune=") for a in args):
            return "git gc --prune permanently deletes unreachable objects"
        return None

    return None


# Examine each sub-command independently; newlines are separators too,
# so multi-line commands cannot hide a violation on line 2+.
for sub_cmd in split_shell_commands(cmd):
    sub_cmd = sub_cmd.strip()
    if not sub_cmd:
        continue
    try:
        tokens = shlex.split(sub_cmd, comments=True)
    except ValueError:
        tokens = sub_cmd.split()

    # Strip wrapper/alias-bypass prefixes and env assignments (any case):
    # \git, command git, env [KEY=VAL...] git, KEY=VAL git
    clean = []
    skipping_prefix = True
    for tok in tokens:
        if skipping_prefix:
            if tok in ("command", "env", "exec", "nohup", "time", "sudo", "doas"):
                continue
            if re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", tok):
                continue
            if tok.startswith("-"):
                continue
            skipping_prefix = False
        clean.append(tok.lstrip("\\"))

    reason = violation(clean, tokens)
    if reason:
        msg = (
            f"BLOCKED: history-rewriting/destructive git operation ({reason}).\n\n"
            "git clean -f*, unscoped git branch -D, git rebase, git tag -d, git filter-repo,\n"
            "git filter-branch, git commit --amend, stash clear/pop/branch,\n"
            "and unscoped stash drop,\n"
            "git push --delete, git update-ref -d, git reflog expire, and git gc\n"
            "discard commits/work or rewrite history, so they require explicit user\n"
            "confirmation before ever running - even inside the Local System\n"
            "Management Zone, where raw git is otherwise pre-authorized (see\n"
            "local_system_zone.md's \"Still hard\" list, and its catch-all: \"any\n"
            "other command that discards commits, discards uncommitted work, or\n"
            "rewrites history\").\n\n"
            "After explicit user confirmation, scoped forms are `git -C <absolute-dir>\n"
            "branch -D <branch>` for one branch, `git -C <absolute-dir> push --delete\n"
            "<remote> <branch>` for one remote branch, and `git -C <absolute-dir>\n"
            "stash drop stash@{n}` for one stash entry. `stash clear`, `stash pop`, and\n"
            "`stash branch` remain blocked. For every other blocked operation,\n"
            "ask the user to confirm and have them run it manually - this hook\n"
            "cannot grant a\n"
            "one-time exception."
        )
        print(msg)
        sys.stderr.write(msg + "\n")
        sys.exit(2)

sys.exit(0)
PYEOF
