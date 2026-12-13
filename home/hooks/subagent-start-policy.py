#!/usr/bin/env python3
"""Add the primary-session work boundary to every delegated Codex agent."""

import json
import sys

POLICY = (
    "Delegated-agent rules: do not run builds, tests, linters, formatters, type checks, "
    "benchmarks, or commit-gate commands. Do not stage, commit, or push. Work only "
    "within the files and responsibility assigned to you; preserve other agents' "
    "changes. Read the named current AI.md/SPEC.md sections from disk when you start, "
    "and re-check them before reporting; the primary agent's summary is not a substitute. "
    "Report the exact validation commands the primary session should run. "
    "The primary session alone performs validation and commit workflows."
)

sys.stdin.buffer.read()
json.dump(
    {
        "hookSpecificOutput": {
            "hookEventName": "SubagentStart",
            "additionalContext": POLICY,
        }
    },
    sys.stdout,
)
sys.stdout.write("\n")
