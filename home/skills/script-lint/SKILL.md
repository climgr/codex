---
name: script-lint
description: Check CasjaysDev script conventions and run ShellCheck on bash/sh scripts through the test/lint gate wrapper.
---

Run ShellCheck directly on the target scripts through the test/lint gate wrapper:

Use the Codex custom agent `script_lint` for the CasjaysDev convention audit,
passing the target scripts or scope the user specifies. Its findings do not
replace the direct lint run required by the commit gate.

`bash "$HOME/.codex/hooks/test-lint-run.sh" lint -- shellcheck <script paths>`

The primary session owns lint execution; do not delegate lint commands to a
subagent. Report the agent's findings and the direct lint command's actual
result without filtering either.
