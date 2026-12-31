---
name: Execution hierarchy
description: QEMU/KVM > Incus > Docker > host; tier purpose, image selection, cleanup rules
type: user
---

Never run anything directly on the host unless no lower option works. Always use the lowest viable level:

1. **QEMU/KVM** — full OS isolation; required when the test needs a real kernel, firmware, or hardware emulation
2. **Incus** — distro-level tests that require systemd or a full init system; preferred for service installs and OS config testing
3. **Docker** — build, unit test, and integration work that does not need systemd; always use the official alpine variant for the stack
4. **Host** — last resort only (e.g. USB device access with no passthrough, host socket that cannot be forwarded)

## Image selection by tier

| Tier | Image to use | When |
|------|-------------|------|
| Docker | Maintained toolchain image: `casjaysdev/go:latest`, `casjaysdev/rust:latest`, `casjaysdev/android:latest`, `node:alpine`, `python:alpine`, etc. | Build, test, debug — never debian/ubuntu based |
| Incus | Distro image matching the target OS | systemd, service installs, OS config, distro compatibility |
| QEMU/KVM | Full OS image matching the target OS | Kernel-level, firmware, hardware emulation, full install testing |

## Cleanup rules

- **Stop and remove immediately** — every container, VM, volume, network, and temp file must be torn down as soon as it is no longer needed. Never leave them running until session end.
- **Track what you start** — note the name/ID of every container or VM before starting it; guarantee it appears in the cleanup step of the same task.
- Only remove resources created by the current project — never `docker system prune` or broad sweeps.
- Identify resources by name/label/prefix before removing; if uncertain, list and ask.
- **List by pattern, remove by exact name** — list only resources whose names start with `{project_name}-` (`docker ps -a --filter "name=^{project_name}-"`, `incus list "^{project_name}-"`); verify every listed name carries the prefix, then stop or delete one exact name at a time. Never remove by pattern, use `incus stop --all`, or delete from an unfiltered list.
- **An exited container is a leak** — it skipped `--rm`; remove it by its exact name with `docker rm -v` so anonymous volumes are removed too.
- **Never touch shared Incus infrastructure** — images, profiles, networks, storage pools, projects, and custom volumes the test did not create.
- **Test scripts clean up on every exit path** — register `trap cleanup EXIT INT TERM` before starting the first container or instance, and remove only recorded names for resources created by that script (containers, sidecars, networks, and volumes).

## Instance budget

A test needs a handful of instances, never one per distro or per package.
The tier order above is unchanged; this caps how many of any tier a project
may hold at once.

- **At most 4 running at once per project** across VMs, Incus instances, and
  detached containers (`CODEX_MAX_TEST_INSTANCES`, default 4). The shape is
  1-2 servers plus 2-3 clients, never a matrix.
- **Never one instance per distro, per package, or per variant.** Test a
  representative one, or run variants one after another in a single reused
  instance, tearing it down between variants.
- **Never launch from a loop, `xargs`, `parallel`, or `seq`.** One instance
  per command, so the cap is checked on every launch.
- **Over the cap needs the user's say-so.** Ask before raising
  `CODEX_MAX_TEST_INSTANCES`; never raise it to get a task done.
- Mechanically enforced by `limit-test-instances.sh`, which counts instances
  named `{project_name}-*` and fails open when no runtime answers. Agent
  concurrency is capped separately at four spawned-agent threads per session
  (excluding the primary thread) by
  `[agents].max_concurrent_threads_per_session` in `home/config.toml`.

## Incus Instance Naming

Every Incus instance started by AI must follow the same naming schema as Docker containers:

```
{project_name}-XXXXXXXX
```

where `XXXXXXXX` is exactly 8 random lowercase hex characters — identical to the Docker `--name` convention.

```bash
SUFFIX=$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n' | cut -c1-8)
INSTANCE="{project_name}-${SUFFIX}"
NETWORK="{short_name}-${SUFFIX}"

incus launch {image} "${INSTANCE}" --network "${NETWORK}"
incus exec "${INSTANCE}" -- {command}
# ... work ...
incus delete --force "${INSTANCE}"
```

Rules:
- Always generate the suffix before the launch command; store it in a variable
- The instance name is the primary key for cleanup — record it immediately after launch
- Never use generic names (`test`, `temp`, `dev`) that cannot be traced to a project
- In Makefile targets: `SUFFIX=$$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n' | cut -c1-8)`
- **Cap every Incus container at launch** — `-c limits.cpu=2 -c limits.memory=4GiB -c limits.cpu.priority=2`; the low CPU priority prevents tests from starving other host work
- **Bound every `incus exec`** with `timeout {seconds}` so a hung command cannot hold the run

## Virtual Machine Test Requirements

Use a real VM only when a test needs its own kernel, firmware, hardware emulation, or a cold power cycle. A project may add an optional standalone `tests/virt.sh`; keep it separate from `tests/run_tests.sh`.

- Supported hypervisors are Incus `--vm`, libvirt (`virsh`/`virt-install`), and VirtualBox (`VBoxManage`). Detect the available option and report exit `69` with a reason when none is usable or hardware virtualization is unavailable.
- Use the `{project_name}-XXXXXXXX` name, clean up with a trap, and count the VM against the project instance budget.
- Set CPU priority before the first test: libvirt uses `virsh schedinfo NAME --live --config cpu_shares=$VIRT_CPU_SHARES` (default `256`); VirtualBox uses `VBoxManage modifyvm NAME --vm-process-priority low`. Incus VM has no CPU priority setting; its configured caps are the limit.
- Secure Boot is platform specific. `VIRT_SECUREBOOT=off` disables it: Incus needs `-c security.secureboot=false` and, for non-UEFI guests, `-c security.csm=true`. Libvirt and VirtualBox default to BIOS firmware.
- Remove the VM and its storage when done: `incus delete --force NAME`; for libvirt, destroy if running then `virsh undefine NAME --remove-all-storage --nvram`; for VirtualBox, power off if running then `VBoxManage unregistervm NAME --delete`.

## Incus Network Isolation

Test instances must run on an isolated network — never on the default bridge:

```bash
incus network create {short_name}-XXXXXXXX
incus launch {image} {project_name}-XXXXXXXX --network {short_name}-XXXXXXXX
# ... run tests ...
incus delete --force {project_name}-XXXXXXXX
incus network delete {short_name}-XXXXXXXX
```

An Incus network name is a host interface name (15 characters at most):
`{short_name}` is the first 6 characters of `{project_name}` (the whole name
when shorter). Record the exact name and delete the network by it, after its
instances.

Rules:
- Create a dedicated network before the first test instance starts; delete it after the last instance stops
- Never attach test instances to `lxdbr0` or any shared bridge
- Instances in the test network can reach each other by instance name via Incus DNS; no host port forwarding needed for inter-instance traffic
- Track the network name alongside instance names for cleanup

## Container Network Isolation

Test containers must run on an isolated network — never on the default bridge:

```bash
docker network create --driver bridge {project_name}-XXXXXXXX
# ... run containers with --network {project_name}-XXXXXXXX ...
# clean up immediately after
docker network rm {project_name}-XXXXXXXX
```

Rules:
- A test network uses `{project_name}-XXXXXXXX` (exactly 8 lowercase hex characters)
- Create a named network before the first test container starts; tear it down after the last container stops
- Never use `--network host` in tests — it exposes the container to the host network and other services
- Containers in the test network can communicate by service name; no host port mapping required for inter-container traffic
- Track the network name/ID alongside container IDs for cleanup

## One Run Per Project

- A project has one active build or test run at a time. A run may contain one
  toolchain container and its declared sidecars; a second independent run is
  blocked, including a focused check.
- Do not keep a container alive only to enter it later (`sleep infinity`,
  `tail -f /dev/null`). A container without `--rm` must be stopped and removed
  explicitly; remove anonymous volumes with `docker rm -v`.
- Before reporting a completed run, confirm its project-named containers,
  networks, and volumes have been removed.

## Container / Instance Lifetime

Every container or Incus instance started by AI must have an explicit lifetime — never leave one running indefinitely:

- **Test containers / instances:** stop and remove immediately after the test completes (pass or fail)
- **Build containers:** `--rm --name {project_name}-XXXXXXXX` on all `docker run` invocations; self-remove on exit. `XXXXXXXX` is exactly 8 random lowercase hex characters (`$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n' | cut -c1-8)`) — the suffix prevents "container name already in use" collisions when multiple agents run concurrently, and the name makes targeted cleanup (`docker stop {project_name}-XXXXXXXX`) possible when a container hangs. Never launch an unnamed container — an anonymous `--rm` container that hangs can only be found by image-grepping `docker ps`.
- **Incus instances:** `incus launch {image} {project_name}-XXXXXXXX`; `incus delete --force {project_name}-XXXXXXXX` when done; same 8-char random suffix convention as Docker
- **Long-running service containers (integration tests):** set a `--stop-timeout` and enforce it; if a container has not exited within 60s of `docker stop`, force-kill with `docker kill`
- **`--rm` exception for multi-container/multi-instance integration testing:** `--rm` (Docker) is required on every build/one-off/unit-test container, no exception. It is optional only on a **detached** (`-d`/`--detach`) container that is part of a comprehensive integration test — e.g. a server container a client container or test suite talks to across several steps. A crashed `--rm` container is wiped before its logs/state can be inspected, which is what makes that kind of testing "impossible" with `--rm` forced; enforced by `enforce-docker-rm.sh`, which exempts `--rm` only when `-d`/`--detach` is present. `--name` stays mandatory in every case, exempt or not. Anything launched without `--rm` still must be torn down explicitly (`docker rm -v`/`docker rm -f -v`) once inspection is done; `-v` removes anonymous volumes that a plain `docker rm` leaves behind. The exception drops the auto-remove flag, never the cleanup obligation. Incus instances are unaffected here: they were never required to pass an ephemeral (`--ephemeral`/`-e`) flag, so a persistent test instance already follows this same "keep it for inspection, delete it explicitly when done" pattern with no hook change needed.
- **No containers or instances survive a session end** — everything started during a session must be stopped before the session ends

If a container must remain running after the session (e.g. a dev environment started at user request), document its name/ID explicitly and tell the user — never leave one silently running.

## System Paths Are Never Written

Host files are never written, replaced, or deleted under `/usr`, `/bin`,
`/sbin`, `/lib`, `/lib64`, `/etc`, `/var`, `/opt`, or `/boot`. On current
systems `/bin`, `/sbin`, and `/lib` may point into `/usr`. Outside the project
and its project temp tree (`${TMPDIR:-$HOME/.local/tmp}/{project_org}/{internal_name}/`),
do not write unless the task names the exact destination. The Local System
Management Zone permits only an exact user-authorized host path.

- System-wide installations use the OS package manager.
- Stage downloaded binaries in project temp, validate them, then install them
  to a user-level path. A staged download does not authorize a system path.
- Fake commands in tests are written only under a per-run directory created
  with `mktemp -d` inside project temp. Before writing, verify the variable is
  non-empty, the directory exists, and its `realpath` stays inside project
  temp. Put it first on `PATH` for the child process only, remove it on exit,
  and run the test in a container or VM.
- Report modified system files at once. Never repair them silently; package
  reinstallation requires the user's direction.
- `protect-host.sh`, `apply-patch-policy.py`, and `no-forbidden-files.sh`
  block writes to core executable, library, and boot directories.

## Scope

**This applies to everything:** build toolchains (`cargo`, `gradle`, `go build`), project binaries, `./scripts/`, `./tests/`, and system install scripts.

**Why:** install scripts modify OS config and install system services — running them on the host trashes the developer's machine.

**Scripts that seem to require host access** (`install-to-device.sh`, `dev-shell.sh`, some `./tests/*`): still check whether a VM or container can satisfy the requirement (USB passthrough, socket forwarding, Docker-in-Docker) before falling back to host.

---

## Project Toolchain Image

### Bash inside containers

Alpine-based images (`alpine`, `python:alpine`, `node:alpine`) provide BusyBox
`sh`, not Bash. Scripts with `#!/bin/bash`, `bash -c`, arrays, `[[ ]]`, or
`set -o pipefail` need an image that has Bash, such as `python:slim`,
`node:slim`, or `debian:stable-slim`, or must install Bash in the image first
with `apk add --no-cache bash`. A one-line POSIX `sh -c` check needs neither.
Choose the test image for the interpreter its scripts need.

> **Go, Rust, Android, and Blood projects default to no `docker/Dockerfile.build`.** For Go use `casjaysdev/go:latest` directly; for Rust use `casjaysdev/rust:latest` directly; for Android use `casjaysdev/android:latest` directly; for Blood use `casjaysdev/blood:latest` directly. Exceptions: an image declared in IDEA.md/SPEC.md/AI.md wins; if `docker/Dockerfile.build` exists (genuine custom need, `FROM` the matching casjaysdev image), use its `:build` image like any other language.

For all other languages: before running any build, test, lint, or tool command, check whether the project has a `docker/Dockerfile.build`. If it does, the project ships a toolchain image tagged `{project_org}/{project_name}:build` (typically `ghcr.io/{org}/{name}:build`). Pull and run inside that image — never on the host, never in a generic `node:alpine` / `python:alpine` container. Generic alpine variants are only a fallback for projects without `docker/Dockerfile.build`.

If the image is not in the registry, do not build it inline — stop and tell the user to trigger `build-toolchain.yml` via `workflow_dispatch`.

**Exposed host ports — use the range for the project kind:** `64000`–`64999` for Go/Rust/Blood template projects, `63000`–`64999` for composemgr stacks, and `62000`–`64999` otherwise. Pick a random port within that range with `__random_port`.

**Bootstrap order** — when adding `docker/Dockerfile.build` to a non-Go/Rust/Android/Blood project: commit it alone first, trigger `build-toolchain.yml` via `workflow_dispatch`, verify the image is in the registry, then commit `ci.yml`/`release.yml`. Never commit a CI workflow that uses the build image before the image exists.

## Docker Run Conventions

- **`docker run` must use `--rm --name {project_name}-XXXXXXXX`** — every batch build/one-off/unit-test container must self-remove on exit AND carry a name for targeted cleanup. `XXXXXXXX` = exactly 8 random lowercase hex characters (`$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n' | cut -c1-8)`; in Makefiles: `$$(head -c6 /dev/urandom | od -An -tx1 | tr -d ' \n' | cut -c1-8)`). The random suffix makes concurrent runs collision-free, and `docker stop {project_name}-XXXXXXXX` / `docker ps --filter name={project_name}-` gives precise cleanup without broad sweeps. Never use `-it` for batch commands (breaks CI — no TTY); `-it` is only for interactive shells. **Exception:** a detached (`-d`/`--detach`) container in a multi-container integration test may omit `--rm` (see "Container / Instance Lifetime" above) — `--name` is still required.
- **Resource limits on all toolchain containers** — always pass `--memory=$(DOCKER_MEM) --cpus=$(DOCKER_CPUS)` where both vars default to `8g` and `2` respectively (`8g` because a full test run is killed at `4g` and `6g` left no headroom beside the Go vulnerability scan; overrideable per project or per machine), plus `--cpu-shares=$(DOCKER_CPU_SHARES)` (default `256`, so a build never starves the host's other work), `--no-healthcheck` (a one-shot build container must not poll the image's service HEALTHCHECK), and a `timeout -k 30 $(DOCKER_TIMEOUT)` prefix (default `3600` seconds) so a hung step never holds a container for hours. One container per Makefile target: the whole sequence runs in one `sh -c`, never a container per step or platform. When many Codex instances each spawn multiple agents that each launch containers, the machine runs out of CPU/memory without per-container caps.
- **Go build cache must be project-scoped** — `GO_BUILD ?= $(HOME)/.cache/go-build/$(PROJECT_NAME)`. The Go compile cache (`~/.cache/go-build`) is NOT safe for concurrent writes from separate `go` processes; a shared path across projects causes corruption and stalls. The module download cache (`GO_CACHE = ~/go/pkg/mod`) IS safe to share (Go uses file locking for writes). Rust's sccache and cargo registry are also safe to share; the Cargo target dir is NOT — scope it per project (`CARGO_TARGET ?= $(HOME)/.cache/cargo-target/$(PROJECT_NAME)`).
- **Dev images: rolling tags** — never pinned
- **Target `linux/amd64` + `linux/arm64`** by default
- **Container startup chain: `tini → entrypoint.sh → app`** — never override or bypass; all startup customization goes in `entrypoint.sh`
- **Test container network isolation** — always create a named bridge network for tests; never use the default bridge or `--network host`
- **Toolchain containers must mount their package cache** — declare cache paths with `?=` so host env vars with custom locations are honored; `@mkdir -p $(CACHE_DIR)` before every `docker run`; see `makefile_conventions.md` for the full cache-mount table

## Port Binding

**Internal (container-to-container) ports — keep the standard port.** Services that are never exposed to the host (databases, caches, internal APIs, message queues) use their canonical port on the container network (`5432`, `3306`, `6379`, `5672`, etc.). No host binding, no random port.

**Exposed (host-facing) ports — use a random port in the range for the project kind listed above.** This applies to any service with a `ports:` mapping to the host: HTTP/HTTPS apps, reverse proxies, admin UIs, and any other endpoint a browser or external tool connects to directly.

- Bind to `172.17.0.1:{random_port}:{internal_port}` (Docker bridge gateway). Never `0.0.0.0`, `localhost`, or `127.0.0.x` — `0.0.0.0` exposes to all interfaces; `127.0.0.x` is host-only and excludes container-to-host reach.
- Pick the port at runtime using `__random_port`. When the port must survive between runs — save it to the project's config file on first generation and reload on subsequent runs. Use `__save_credential` / `__load_credential` for `KEY=VALUE` stores.

## Compose Test Stacks

- A compose stack for testing runs from a copy of the compose file in the project temp directory (`${TMPDIR:-$HOME/.local/tmp}/{project_org}/{internal_name}/runs/{internal_name}-XXXXXX/`, volumes under that directory's `volumes/`), then `docker compose down` and removal of the run directory; see `tempdir_conventions.md`.
- Never run docker compose in the project directory, never with `--project-directory` pointing at the project root, and never mount volumes under `{project_root}/volumes/`.
- AI never runs a project's `docker-compose.yml` or `docker-compose.dev.yml` directly; those are human-only. The temp-directory copy is the test form.

`docker-compose.yml` must work out of the box with zero configuration — every settable value has a sane default as a fallback so a missing or empty `.env` never breaks the stack. Users may override any value via `.env` or environment variables; if a value is unset or misconfigured the default takes over. Never require `.env` to exist, never fail silently on a bad value.

## Reverse Proxy

When a service needs a host-level nginx reverse proxy, generate the vhost at `/etc/nginx/vhosts.d/{hostname}.conf` following the template in `nginx_conventions.md`. TLS cert always at `/etc/letsencrypt/live/domain/` (literal `domain` directory).

## Temp Dirs

Never hardcode `/tmp`; use `${TMPDIR:-$HOME/.local/tmp}`; always `{project_org}/{internal_name}/` rooted (runs under `runs/`) — see `tempdir_conventions.md`.

## Container-Written Files

A CI step or script that mounts a host directory into a container leaves its output removable by the user who cleans it. Run the container as that user with `--user "$(id -u):$(id -g)"`, or, when it must run as root or a service account, remove or `chown` the files back from inside the container before it exits, in the cleanup trap.

## Image Cleanup

- An image this project built is removed once the task no longer needs it (`:latest` from `make docker` included), unless the user asked to keep it
- Ours means the last part of the repository name is `{internal_name}` or starts with `{internal_name}-`, under any registry or none, so every local image a script or recipe tags is named that way
- List with `docker images --format '{{.Repository}}:{{.Tag}}' | grep -E '(^|/){internal_name}(-[^/:]*)?:'`, verify, then `docker rmi` one exact `repository:tag` at a time
- The end-of-task check covers images as well as containers, networks and volumes
- Never remove a pulled base or service image (`casjaysdev/*`, `golang`, `rust`, `alpine`, `ubuntu`, database or browser images) or another project's image
