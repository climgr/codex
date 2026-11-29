---
name: rust-lint
description: Check CasjaysDev Rust conventions and run Clippy for the current project through the test/lint gate wrapper.
---

Run Clippy inside the maintained Rust toolchain container through the
test/lint gate wrapper. Start from the Rust project root; keep Cargo caches
outside the checkout and scope compiled artifacts to this project:

Use the Codex custom agent `rust_lint` for the CasjaysDev convention audit,
passing any project or path scope the user specifies. Its findings do not
replace the direct lint run required by the commit gate.

```bash
PROJECT_ROOT="$PWD"
PROJECT_NAME="${PROJECT_ROOT##*/}"
CARGO_CACHE="${CARGO_CACHE:-$HOME/.cargo}"
RUSTUP_CACHE="${RUSTUP_CACHE:-$HOME/.rustup}"
SCCACHE_CACHE="${SCCACHE_CACHE:-$HOME/.cache/sccache}"
CARGO_TARGET="${CARGO_TARGET:-$HOME/.cache/cargo-target/$PROJECT_NAME}"
mkdir -p "$CARGO_CACHE" "$RUSTUP_CACHE" "$SCCACHE_CACHE" "$CARGO_TARGET"
bash "$HOME/.codex/hooks/test-lint-run.sh" lint -- \
  timeout -k 30 600 docker run --rm --no-healthcheck \
  --memory=4g --cpus=2 \
  -v "$PROJECT_ROOT":/app \
  -v "$CARGO_CACHE":/usr/local/share/cargo \
  -v "$RUSTUP_CACHE":/usr/local/share/rustup \
  -v "$SCCACHE_CACHE":/root/.cache/sccache \
  -v "$CARGO_TARGET":/app/target \
  -w /app \
  -e RUSTC_WRAPPER=sccache \
  casjaysdev/rust:latest cargo clippy --all-targets --all-features -- -D warnings
```

The primary session owns lint execution; do not delegate lint commands to a
subagent. Report the agent's findings and the direct lint command's actual
result without filtering either.
