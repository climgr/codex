---
name: Shell lifetime conventions
description: Codex command duration, session tracking, polling, background-process ownership, and follow-mode bounds; Bash payloads are checked by bound-shell-lifetime.sh
type: user
---

Keep every shell command bounded to its operation. Codex Bash payloads are checked by `bound-shell-lifetime.sh`. Use tracked command sessions for long-running work; never confuse the initial wait setting with a process deadline.

## Process deadlines and sessions

- Use an OS-level `timeout` deadline in seconds for shell commands: lookups/status ≤60s, network/package operations ≤300s, and builds/tests ≤600s. Never pass these seconds as `yield_time_ms`.
- `exec_command`'s `yield_time_ms` controls how long the tool waits before returning. It does not stop the process; the tool accepts at most 30000 ms.
- If `exec_command` returns a `session_id`, keep using that exact session. Poll it with `write_stdin` and a bounded wait; do not launch a duplicate command because the first call yielded.
- Keep each blocking wait at or below 60000 ms. A wait timeout is not proof that the process ended; poll the same live session or inspect its authoritative output.
- A command expected to exceed its normal tier should start in a tracked session from the beginning, with an OS-level deadline appropriate to the work. Keep its output and exit status available through the session.
- After a process is killed for exceeding a deadline, never retry the unchanged command with the same deadline. For builds or tests, retry only the affected package/module in a tracked session with an appropriate longer deadline; do not repeat the broad suite.
- The first containerized build or test may need extra time for image pulls, dependency downloads, and compilation; allow up to 600s or use a tracked session with a longer deadline.
- After a partial test run, rerun only the failing package or module (for example, `go test ./pkg/...` or `cargo test -p {crate}`). Do not rerun a passing suite just to check it again.

## Polling and waiting

- Do not poll for harness-tracked work such as subagents or background tasks; wait for its completion notification instead. Sentinel-file polling loops are forbidden.
- Bound external-state polling with an OS-level `timeout` or an iteration cap. Never use an unbounded `while true`/`until` loop with `sleep`.
- Do not use open-ended sleeps or a single sleep longer than 600 seconds. For longer waits, end the turn or use a scheduler.

## Detachment and background processes

- Do not detach work with `nohup`, `setsid`, or `disown`; use a tracked command session so output, exit status, and cancellation remain available.
- If a shell command uses `&`, capture `PID=$!` and wait for it or otherwise retain ownership. Stop task-owned background processes when their output is no longer needed.

## Follow modes

- Keep `tail -f` and `watch` inside an OS-level `timeout` with a duration in seconds. Otherwise, read the file or status once.

## Exemptions

- A command already wrapped in an OS-level `timeout` has a hard process deadline.
- Container-mediated payloads follow the cleanup rules and `enforce-docker-rm.sh` policy.
