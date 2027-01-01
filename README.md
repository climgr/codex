# climgr/codex

Codex user configuration maintained by the `climgr` organization. `install.sh` deploys configuration from `home/` into `~/.codex/` and skills into `~/.agents/skills/`.

## Contents

| Path | Purpose |
|------|---------|
| `home/AGENTS.md` | Global Codex instructions, including scoped cleanup of identified temp/cache artifacts while protecting system roots and broad sweeps |
| `home/config.toml` | User-level Codex settings |
| `home/rules/*.rules` | User-level command execution policies |
| `home/hooks.json`, `home/hooks/` | Lifecycle hook wiring and scripts; file-write and Bash attribution checks permit approved vendored paths while secret scans remain active; direct Bash, patch, and file-write hooks block writes to core executable, library, and boot directories, while system binaries are installed through the OS package manager; host toolchain policy routes project test runners, dependency-aware linters, and package/build tools through containers while allowing static text checkers; `shfmt -d` and `shfmt -l` with `-i 2 -ci` count as lint checks, and Bash, sh, zsh, and fish `-n` checks count as syntax checks; the gate recognizes additional test/lint commands and wrapper forms; staged GitHub/Gitea/Forgejo workflows are checked for full action pins and CI policy, with `act --list` only for GitHub (`TEST_LINT_GATE_OVERRIDE=1` is user-directed); generated container and Incus names use eight-character lowercase hexadecimal suffixes, and container cleanup removes anonymous volumes; required project and organization/user spec reads are marked from the actual resolved file path even when it differs from the tool's working directory; an organization/user `.github/AI.md` is the selected spec when present; parent organization/user AI.md satisfies the child-repo read marker, changed umbrella specs must be re-read, and child AI.md/SPEC.md reads are not required by that hook; spec-read markers are session-scoped because PreToolUse may omit agent identity, and compaction clears them; spec-collection repos without a readable root Markdown spec are exempt from the session re-read gate; `gitcommit` accepts `--dir` forms `all`, `spec`, and `push` with a literal absolute path (shell variables and placeholders are rejected); `spec` commits skip source test/lint gates; the spec-guard bypass uses `BYPASS_HOOKS=1 SPEC_GUARD_ALLOW=1 true [absolute/project/path]` and the path must be supplied when the `gitcommit --dir` target differs from the current project; the test/lint gate wrapper does not record spec-read markers; `BYPASS_HOOKS=1 <command>` skips the read-drift, test/lint, doc-sync, and workflow-validation hooks while unknown hooks remain enforced |
| `home/hooks/limit-test-instances.sh` | Enforces the per-project cap on running VMs, Incus instances, and detached containers |
| `home/hooks/classify-test-lint.py` | Classifies test runners, project test/lint scripts, and linters across supported languages; recognizes that Go, Rust and Blood template `make test` targets include lint; recognizes containerized `actionlint` entrypoint forms and supported container/VM/SSH wrappers |
| `tests/` | Regression tests for hook gate markers, umbrella spec reads, containerized linter classification, vendor/path exceptions, toolchain guidance, and Codex configuration parsing |
| `home/pretool-hook-result.py` | Converts hook denials to Codex responses and applies the explicit Bash hook bypass only to its allowlisted hooks |
| `home/agents/` | Custom agent TOML definitions |
| `home/skills/` | Codex skills installed into `~/.agents/skills/` |
| `home/skills/asset-creation/` | Casjays Developments image and icon creation skill and its authoritative visual specification |
| `home/memory/` | Indexed conventions, including organization/user umbrella AI.md versus child-project AI.md scope, public-data and no-VCS-command rules for umbrella directories, exact git -C restrictions, project-owned boolean helpers and generated-text whitespace rules, Debian package-install guidance, Blood pre-alpha toolchain, X11/Wayland and NO_COLOR rules, filesystem path checks, and repository metadata/rename rules |
| `home/TEMPLATES/` | Project and feature specifications, including explicit application instance models for `APPLICATION` and `HYBRID` projects |
| `install.sh` | Installs configuration into `~/.codex/` and skills into `~/.agents/skills/` |

## Install

Requires Git and the Codex CLI. Review the installer before running it:

```sh
curl -fsSL https://raw.githubusercontent.com/climgr/codex/main/install.sh | sh
```

The installer fast-forwards the local checkout at `~/.local/dotfiles/climgr/codex`, copies Codex configuration into `~/.codex/`, and installs skills from `home/skills/` into `~/.agents/skills/`. Matching files are overwritten while unrelated files are preserved. It does not install or update Codex, modify authentication, or change MCP servers or plugins.

After installation or hook changes, review and trust hook definitions with `/hooks` in Codex.
