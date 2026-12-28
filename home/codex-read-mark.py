#!/usr/bin/env python3
"""Mark project specs read after a Codex file read or Bash read command."""

import json
import os
import re
import subprocess
import sys

try:
    payload = json.load(sys.stdin)
except (json.JSONDecodeError, OSError, UnicodeDecodeError):
    raise SystemExit(0)
if not isinstance(payload, dict):
    raise SystemExit(0)
tool_input = payload.get("tool_input") or {}
if not isinstance(tool_input, dict):
    raise SystemExit(0)
command = tool_input.get("command", "")
tool_name = payload.get("tool_name", "")
if not isinstance(tool_name, str):
    raise SystemExit(0)
is_bash = tool_name == "Bash"
is_file_read = tool_name == "Read" or re.search(
    r"(?:^|__)read(?:_|$)|^read(?:_|$)|readfile", tool_name, re.IGNORECASE
)
if not is_bash and not is_file_read:
    raise SystemExit(0)
response = payload.get("tool_response")
if is_file_read and isinstance(response, dict) and response.get("isError") is True:
    raise SystemExit(0)
if is_bash and not isinstance(command, str):
    raise SystemExit(0)

cwd = payload.get("cwd", os.getcwd())
if not isinstance(cwd, str):
    raise SystemExit(0)
cwd = os.path.realpath(cwd)


def find_repo_root(path):
    current = os.path.realpath(path)
    if not os.path.isdir(current):
        current = os.path.dirname(current)
    while True:
        if os.path.lexists(os.path.join(current, ".git")):
            return current
        parent = os.path.dirname(current)
        if parent == current:
            return None
        current = parent


project = find_repo_root(cwd)
umbrella_paths = set()
if project:
    parent = os.path.dirname(project)
    if parent != project and not os.path.lexists(os.path.join(parent, ".git")):
        for relative in ("AI.md", os.path.join(".github", "AI.md")):
            path = os.path.realpath(os.path.join(parent, relative))
            if os.path.isfile(path):
                umbrella_paths.add(path)
else:
    for relative in ("AI.md", os.path.join(".github", "AI.md")):
        path = os.path.realpath(os.path.join(cwd, relative))
        if os.path.isfile(path):
            umbrella_paths.add(path)

spec_paths = set()
if project:
    spec_paths = {
        os.path.realpath(os.path.join(project, name)) for name in ("AI.md", "SPEC.md")
    }
read_paths = set()
if is_bash:
    candidates = spec_paths | umbrella_paths
    if re.search(r"(?:^|[/\s\"'])(?:AI\.md|SPEC\.md)(?:$|[\s'\";|&])", command):
        for path in candidates:
            if os.path.isfile(path) and re.search(
                r"(?:^|[/\s\"'])"
                + re.escape(os.path.basename(path))
                + r"(?:$|[\s'\";|&])",
                command,
            ):
                read_paths.add(path)
else:
    for key in ("file_path", "filePath", "filepath", "path", "paths", "files"):
        value = tool_input.get(key)
        values = value if isinstance(value, list) else [value]
        for path in values:
            if isinstance(path, str) and path:
                resolved = os.path.realpath(
                    path if os.path.isabs(path) else os.path.join(cwd, path)
                )
                is_root_markdown = bool(
                    project
                    and os.path.dirname(resolved) == project
                    and os.path.basename(resolved).endswith(".md")
                )
                if os.path.isfile(resolved) and (
                    resolved in spec_paths or resolved in umbrella_paths or is_root_markdown
                ):
                    read_paths.add(resolved)

for path in read_paths:
    normalized = dict(payload)
    normalized["tool_name"] = "Read"
    normalized["tool_input"] = {"file_path": path}
    subprocess.run(
        [
            "bash",
            os.path.join(os.path.dirname(__file__), "hooks", "spec-guard-mark.sh"),
        ],
        input=json.dumps(normalized),
        text=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
