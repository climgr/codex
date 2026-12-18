---
name: Reuse-before-creating conventions
description: search-before-write rules for variables/constants, functions, UI components, and host-level system configuration entries
type: user
---

# Reuse Before Creating

Before writing a new function, variable/constant, UI component, or system
configuration entry, search for an existing one that already covers the
need and reuse or extend it. Only create something new when nothing existing
fits.

## Variables/Constants ("search before write")

Before adding a value, enumerate every place it could already live (config
files, env files, code constants, docs — not just the one you thought of
first) and grep each one; only after all are checked and come up empty is
create/append allowed; replace in place if found in any of them.

## Functions

Grep for an existing function with the same or similar behavior (same
package/module, existing helpers/handlers/validators) before writing a new
one; two near-identical functions differing only by a hardcoded value should
be one function taking that value as a parameter.

## UI Components/Styling

Full rules, including the "everything must be styled, reuse existing
classes/tokens before writing new CSS" convention:
`~/.codex/memory/ui_ux_conventions.md`.

## System Configuration Entries (repos, services, jobs, rules)

Before adding or modifying a host-level config entry, search existing
config by the identifying value for that config's type, not by filename
alone:

- **Package-repo definition** (`/etc/yum.repos.d/*.repo`,
  `/etc/apt/sources.list.d/*`) — grep every existing repo file for the
  **URL/hostname** first, since a custom mirror can live under any filename
- **A service like fail2ban** (`/etc/fail2ban/jail.d/*`) — grep by the
  **jail/section name** or **service filename** it targets
- **A systemd unit or cron/timer entry** — check
  `systemctl list-unit-files`/existing crontabs for the **unit name or
  command** before adding a duplicate
- **A firewall rule** — check the live ruleset (see
  `~/.codex/memory/firewall_conventions.md`) for the **port/service name**
  before adding a redundant or conflicting one

Only create a new entry when the search comes up empty; edit the existing
entry in place otherwise.

## Whole-Topic Inventory

Before the first edit to a topic, list its names, synonyms, filenames, numbers,
limits, and rule words. Search the whole project across code, tests,
documentation, configuration, i18n, templates, examples, trees, checklists,
CI, Makefiles, instruction files, IDEA, TODO, and specs. Read every hit and
classify it as change or keep with a reason or reference. Update every place
that states the rule, search again, and account for every remaining match
before preparing a commit.

Verify each claim in new text against its owner. For every named table, file,
key, route, section, role, command, or ordering, find its definition and confirm
the location, owner, type, and relevant sequence or failure behavior. Check
what happens if a process stops between dependent steps; never assume that
things named together share an owner or location.

Report the inventory terms, hit counts, and remaining references with reasons.
Preserve the defined working set and avoid drive-by edits.
