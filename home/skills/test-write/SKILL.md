---
name: test-write
description: Write tests for existing code — unit tests, integration tests, table-driven tests, fuzz targets. Provide the code to test and describe what coverage is needed.
---

Use the Codex custom agent `test_writer` to handle the target described by the user.
Pass through any file, function, or module scope the user specifies. Report all
generated tests and explanations exactly as returned by the agent; do not
summarize or filter them.
