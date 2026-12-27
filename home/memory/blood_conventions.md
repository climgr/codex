---
name: blood-conventions
description: Blood language projects — templates, build image, commands, layout, targets, tests and security status
type: user
---

# Blood Conventions

Blood is pre-alpha: syntax, APIs, manifests and targets change. Use only what the pinned compiler documents and never carry over Rust syntax, crates, Cargo files or `async`/`await`.

## Templates

`~/Projects/github/claudemgr/blood/` contains `SERVER.md`, `API.md`, `HYBRID.md` and `APPLICATION.md`, copied to a project's `AI.md`. Its `text` code blocks are pseudocode, not compilable Blood.

## Toolchain

Use `casjaysdev/blood:latest`, never the host, and do not add `docker/Dockerfile.build`. The compiler is pinned by `toolchain` in `package.blood` or `workspace.blood`.

| Command | Purpose |
|---------|---------|
| `blood check` | Source and package boundaries |
| `blood lint` | Lint (`--fix --dry-run` previews fixes) |
| `blood test` | Tests |
| `blood build <entry> --dev -o <path>` | Development executable |
| `blood build <entry> --release --target <target> -o <path>` | Release executable |
| `blood pkg add` / `lock` / `update` | Dependencies, recorded in `package.lock` |

The gate is `blood check`, `blood lint` and `blood test`, all in the image (`make test`).

- Package cache: `BLOOD_PKG_CACHE ?= $(PROJECT_TMP_DIR)/blood/cache`, mounted at `/blood-cache`; never mount over the compiler or standard library.
- Output goes to `$PROJECT_TMP_DIR/blood/{bin,release}` with an explicit `-o`; produced binaries run only in a container or VM.

## Layout

- Sources `*.blood` in `src/`, lowercase snake_case; tests beside the code as `*_tests.blood`.
- Directory names are plural (`handlers/`, `models/`, `routes/`); a directory named for one subsystem or surface (`config/`, `gui/`, `tui/`, `ui/`) stays singular.
- Application, server and test logic is Blood; shell only orchestrates builds. Native FFI requires declaration and review.

## Targets and tests

Linux x64 and arm64 are required. Other documented targets (macOS, Windows experimental, WebAssembly, musl) are published only when CI builds and smoke-tests them. Never promise static linkage the target guide does not support; record required runtime libraries and assets.

No numeric line coverage exists: keep a route and behavior inventory with explicit tests for success, failure and access control.

## Security

Blood TLS and cryptography are unaudited pre-alpha: say so in release and security material, never claim an audit. There is no dependency vulnerability scanner; review each package's source and license by hand.
