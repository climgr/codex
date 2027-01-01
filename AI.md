# climgr/codex — Implementation Spec

This repository is the source for user-level Codex configuration and skills. `install.sh` maps configuration from `home/` into `~/.codex/` and skills into `~/.agents/skills/`, overwriting matching files while preserving unrelated files.

## Repository layout

- `home/AGENTS.md` — global Codex instructions installed to `~/.codex/AGENTS.md`.
- `home/config.toml` — user-level Codex defaults.
- `home/rules/*.rules` — user-level Codex command execution policies.
- `home/hooks.json` and `home/hooks/` — Codex lifecycle configuration and hook scripts, including vendor-aware attribution scanning and umbrella AI.md spec-read enforcement for child repositories.
- `home/agents/*.toml` — custom Codex agent definitions.
- `home/skills/*/SKILL.md` — Codex skills installed to `$HOME/.agents/skills/`.
- `home/skills/asset-creation/references/casjays-image-spec.md` — authoritative CasjaysDev Brand Identity & Artwork Generation Standard v3 used by the asset-creation skill.
- `home/memory/` — indexed convention files, including organization/user umbrella AI.md versus child-project AI.md scope, public-data and no-VCS-command rules for umbrella directories, exact git -C restrictions, project-owned boolean helpers and generated-text whitespace rules, Blood pre-alpha language rules, `boolean_conventions.md`, `filesystem_conventions.md`, and `repository_conventions.md`.
- `home/TEMPLATES/` — reusable project and feature specifications; `BASE.md` requires `APPLICATION` and `HYBRID` IDEA files to declare the supported application instance model.
- `install.sh` — clones or updates `https://github.com/climgr/codex` and deploys the Codex configuration and skills from `home/` to their user-level locations.

## Installer requirements

- Require `git` and the `codex` CLI to be available.
- Store the local checkout at `$HOME/.local/dotfiles/climgr/codex`.
- Update an existing checkout with a fast-forward-only pull; never discard its local changes.
- Refuse to replace a non-git path at the checkout location.
- Copy the Codex configuration from `home/` to `$HOME/.codex/`, overwriting matching files without deleting unrelated user files.
- Copy `home/skills/` to `$HOME/.agents/skills/`, overwriting matching skills without deleting unrelated user files.
- Mark installed shell hooks executable.
- Protect core system and boot directories from direct writes
  through Bash commands, patch tools, and file-write hooks; document
  package-manager and isolated temporary/user-level installation paths as the
  supported alternatives.
- Do not update Codex itself, alter Codex authentication, or add/remove MCP servers or plugins.
- Tell the user to review changed hook definitions with `/hooks` in Codex.

## Codex compatibility

All deployed behavior must use Codex-supported formats and paths. Use `AGENTS.md` for instructions, TOML for custom agents and config, `.rules` files for command execution policies, `SKILL.md` for skills, and Codex lifecycle events in `hooks.json`. Keep provider-specific behavior out of the configuration unless Codex supports it directly.

## Verification and commit

There is no build step. Before committing changes:

1. Run shell syntax checks through `bash "$HOME/.codex/hooks/test-lint-run.sh" test -- <command>` so Codex can verify the exit status; run `bash -n` on changed Bash scripts and `sh -n install.sh` through that wrapper. Run read-only shell formatting checks with `shfmt -d -i 2 -ci` or `shfmt -l -i 2 -ci` through the lint wrapper.
2. Run the applicable script lint workflow.
3. Validate `home/config.toml`, all agent TOML files, and `home/hooks.json` with parsers.
4. Update this file and `README.md` when installer behavior or repository contents change.
5. Commit through `gitcommit --dir {project_dir} all` after writing and checking `.git/COMMIT_MESS`.
