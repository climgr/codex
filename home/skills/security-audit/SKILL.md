---
name: security-audit
description: Security-focused review of code, configs, and infrastructure — threat modeling, OWASP audits, secrets scanning, dependency CVEs, auth flows, and hardening. Use before shipping a feature or on demand.
---

Use the Codex custom agent `security_auditor` to handle the target described by the user.
Pass through any path, module, or feature scope the user specifies. Report all
findings exactly as returned by the agent; do not summarize or filter them.
