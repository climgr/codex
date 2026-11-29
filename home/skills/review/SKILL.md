---
name: review
description: Review code changes for correctness, security, reliability, and style. Reviews the current diff (staged + unstaged) or a specific file/function. Use before committing or merging.
---

Use the Codex custom agent `code_reviewer` to handle the target described by the user.
Pass through any file, function, or PR scope the user specifies. Report all
findings exactly as returned by the agent; do not summarize or filter them.
