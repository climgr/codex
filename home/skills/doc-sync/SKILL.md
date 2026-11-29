---
name: doc-sync
description: Sync the triple (help, man page, completions) after a bash script changes. Also syncs README.md when feature or CLI changes warrant it. Use after any script modification.
---

Use the Codex custom agent `doc_sync` to handle the target described by the user.
Pass through the target script or scope the user specifies. Report findings and
changes exactly as returned by the agent; do not summarize or filter them.
