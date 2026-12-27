# Podman stale port rules

In an unprivileged LXC container, Podman before 6.0 can leave the port forwarding rules of a stopped container behind. Traffic then goes to an address that no longer exists.

## What happened

- **2026-12-05:** Traefik restarted twice in a row in container 2030. Ports 80 and 443 timed out from every client, although `ss` showed them listening.
- **2026-12-24:** the playbooks updated Traefik to v3.8.3 in containers 2030 and 2035. Port 443 refused connections on both. The old rules pointed to `10.89.1.2` and `10.89.0.2`, the running containers were on `10.89.1.7` and `10.89.0.5`, and the journal showed `netavark: open container netns`.

## Cause

1. Root in an unprivileged LXC container has only part of the user IDs, so Podman [believes it runs rootless](https://github.com/containers/storage/blob/v1.57.2/pkg/unshare/unshare_linux.go#L408) and keeps its network namespaces in [`/run/user/0/netns`](https://github.com/containers/common/blob/v0.62.3/pkg/netns/netns_linux.go) instead of `/run/netns`.
2. A root login, Ansible included, [mounts a new tmpfs on `/run/user/0`](https://github.com/systemd/systemd/blob/v257/src/login/user-runtime-dir.c), which hides the namespaces created at boot. The last logout removes it, with those created during the session.
3. When a container stops, netavark [opens its namespace before it removes the rules](https://github.com/containers/netavark/blob/v1.14.0/src/commands/teardown.rs). The namespace is missing, so it fails and the DNAT rules stay. The first matching rule wins, so new connections follow the old one.

This is [podman#28504](https://github.com/podman-container-tools/podman/issues/28504), fixed in Podman 6.0 by [container-libs#804](https://github.com/podman-container-tools/container-libs/pull/804). Debian 13 has Podman 5.4.2.

An earlier version of this note blamed a handler that restarted Traefik twice. The case of 2026-12-24 rules that out as the only cause; the one of 2026-12-05 was not analysed again.

Seen in container 2030 on 2026-12-27: `podman inspect traefik --format '{{.NetworkSettings.SandboxKey}}'` gives a path in `/run/user/0/netns`, but that directory does not exist during an SSH session. On the same day, stopping a service in container 2035 failed with `open container netns`.

## How to recognise and clear it

- `nft list ruleset | grep dnat` shows more than one rule for a port, and one of them does not match `podman inspect traefik`.
- A listening socket does not prove the port works: `conmon` holds it open, but the DNAT rules decide where packets go.
- `pct reboot <id>` clears the rules, because they live in the network namespace of the guest.

## Solution

Run Podman in a virtual machine, where root has every user ID.

- Podman 5.4.2 in a Debian 13 virtual machine used `/run/netns`, and a simulated root login left no rules behind.
- In virtual machine 2040 (Fedora 45, Podman 6.2.1), three restarts of Traefik from three SSH sessions left two rules, both for the running container.

Containers 2030 and 2035 were replaced by virtual machines on 2026-12-27 ([ADR 21](../adr/0021-fedora-virtual-machines.md)).
