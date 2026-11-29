---
name: rpm-build
description: Author an RPM spec file and run the full build workflow for a CasjaysDev package — own binaries (Go/Rust), own scripts, own services, and third-party repackaging. Generates spec file, Docker build command, signing steps, and createrepo_c invocation.
---

Use the Codex custom agent `rpm_builder` to handle the target described by the user.
Pass through any package name or spec file the user specifies. Report findings,
generated files, and commands exactly as returned by the agent; do not summarize
or filter them.
