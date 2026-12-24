# 15. Wealthfolio stop signal

Date: 2026-12-24

Status: Accepted

## Context

Every stop of the Wealthfolio service on container 2035 ends with "StopSignal SIGTERM failed to stop container wealthfolio in 10 seconds, resorting to SIGKILL", then a netavark netns cleanup error and "Failed with result 'exit-code'". It happened six times in `journalctl -u wealthfolio`, once during a stop-mode backup on 2026-12-24.

The other Quadlet containers stop on SIGTERM: none of the four units on container 2030 was ever killed; Traefik on container 2035 was killed once, not investigated.

The cause is in the image and the server:

- The image has no entrypoint, no init and no stop signal: `wealthfolio-server` runs as PID 1 (image configuration of `3.13.1` and `3.14.1` on Docker Hub).
- The server installs no signal handler: it calls `axum::serve` without `with_graceful_shutdown` ([main.rs at v3.14.1](https://github.com/wealthfolio/wealthfolio/blob/v3.14.1/apps/server/src/main.rs)).
- The kernel delivers to the init of a PID namespace only the signals it has a handler for, apart from SIGKILL and SIGSTOP ([pid_namespaces(7)](https://man7.org/linux/man-pages/man7/pid_namespaces.7.html)). SIGTERM is ignored.

This serves the first purpose, running the homelab.

## Options considered

- **`RunInit=true` in the Quadlet unit.** Strongest argument: one line; catatonit becomes PID 1 and forwards SIGTERM, which then terminates the server at once through the default handler ([podman-systemd.unit](https://github.com/containers/podman/blob/v5.4.2/docs/source/markdown/podman-systemd.unit.5.md), [tini README](https://github.com/krallin/tini#why-tini)). Rejected: the server still dies without a graceful shutdown, so the data is no safer than with SIGKILL.
- **`StopSignal=SIGINT`.** Strongest argument: no init added. Rejected: the server has no handler for SIGINT either, so it is ignored in the same way.
- **A lower `StopTimeout=`.** Strongest argument: shorter stops. Rejected: the stop still ends with SIGKILL.
- **Graceful shutdown in Wealthfolio.** Strongest argument: the only option that lets requests in progress finish and closes the database ([axum `with_graceful_shutdown`](https://docs.rs/axum/0.8.9/axum/serve/struct.Serve.html#method.with_graceful_shutdown)). Not done here: it is a change to Wealthfolio itself; no upstream issue or pull request about it was found on 2026-12-24, and none is opened.
- **An image built from a patched source.** Strongest argument: graceful shutdown without waiting for upstream. Rejected: a fork to maintain at every release fails the six-month test.
- **No change.** Strongest argument: the data is as safe as with `RunInit=true`, and nothing is added. Chosen: the user wants no workarounds, and no differences between the container units; none of the other Quadlet units in `ansible/templates/` sets `RunInit`, `StopSignal` or `StopTimeout`.

## Decision

- The Wealthfolio unit is not changed: each stop waits 10 seconds and ends with SIGKILL.

## Consequences

- Each stop and restart of Wealthfolio, stop-mode backups included, takes 10 seconds longer, and the unit ends in a failed state.
- Committed data is not lost: SQLite transactions are atomic even when interrupted by an operating system crash or power failure ([atomic commit](https://www.sqlite.org/atomiccommit.html)), so also when the process is killed.
- The netavark cleanup error after SIGKILL was not investigated.
- If Wealthfolio adds a SIGTERM handler, the server stops on SIGTERM as PID 1 with no change here.
- Backing out: add `RunInit=true` to `ansible/templates/finance/wealthfolio.container` and run `ansible/finance.yml`.
