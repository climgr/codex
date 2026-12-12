---
name: go-lint
description: Check CasjaysDev Go conventions and run golangci-lint for the current project inside the maintained Go toolchain container through the test/lint gate wrapper.
---

Run Go lint inside the maintained Go toolchain container. Never run Go tools
directly on the host. Create the host cache directories first, then pass the
container command through the test/lint gate wrapper:

Use the Codex custom agent `go_lint` for the CasjaysDev convention audit,
passing any package or path scope the user specifies. Its findings do not
replace the direct lint run required by the commit gate.

```bash
PROJECT_ROOT="$PWD"
if [ -e "$PROJECT_ROOT/.git" ]; then
  PROJECT_ROOT="$(git -C "$PROJECT_ROOT" rev-parse --show-toplevel)"
fi
PROJECT_NAME="${PROJECT_ROOT##*/}"
GO_CACHE="${GO_CACHE:-$HOME/go/pkg/mod}"
GO_BUILD="${GO_BUILD:-$HOME/.cache/go-build/$PROJECT_NAME}"
mkdir -p "$GO_CACHE" "$GO_BUILD"
bash "$HOME/.codex/hooks/test-lint-run.sh" lint -- \
  docker run --rm \
  --name "$PROJECT_NAME-$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n' | cut -c1-8)" \
  --memory=8g --cpus=2 \
  -v "$PROJECT_ROOT":/app \
  -v "$GO_CACHE":/usr/local/share/go/pkg/mod \
  -v "$GO_BUILD":/usr/local/share/go/cache \
  -w /app \
  -e CGO_ENABLED=0 \
  -e GOFLAGS=-buildvcs=false \
  casjaysdev/go:latest golangci-lint run
```

When the user scopes linting to packages, append those Go package patterns to
`golangci-lint run`; otherwise lint the full project. Report the agent's
findings and the direct lint command's actual result without filtering either.

If `golangci-lint` is unavailable in the container, replace the final command
with `go vet ./...`; keep it inside the same container invocation.

The primary session owns lint execution; do not delegate lint commands to a
subagent.
