# 12. Podman with Quadlet for containerized services

Date: 2026-12-06

Status: Accepted; the guests that run Podman are amended by [ADR 21](0021-fedora-virtual-machines.md)

## Context

The photo library ([ADR 13](0013-photo-library-migration.md)) runs as containers: Immich, its database and cache, and Traefik. It is the first containerized service in this repository. The hand-made guests already run their services with Podman: Immich in container 300 with Quadlet units, and the media services in container 310.

This serves the first purpose, running the homelab: one container runtime across the guests is one tool to know after months away.

## Options considered

- **Podman with Quadlet.** Strongest argument: the other guests already use Podman, so the homelab keeps one runtime. Quadlet turns each container into a systemd unit ([Podman 4.4 release notes](https://github.com/containers/podman/releases/tag/v4.4.0)), which Ansible manages as plain files and services. The user also prefers Quadlet to Docker. Chosen.
- **Docker with Docker Compose.** Strongest argument: the only installation path Immich documents ([requirements](https://docs.immich.app/install/requirements)), so its `docker-compose.yml` is used as published. Rejected: a second runtime next to Podman.

## Decision

- Podman from Debian 13 (`5.4.2`), rootful: units in `/etc/containers/systemd`, as in container 300.
- Ansible writes the units with `ansible.builtin.template` and reloads systemd; no `containers.podman` collection.
- Images are pinned by tag and digest, following [ADR 6](0006-opentofu-for-proxmox.md).
- Secrets reach containers through environment files with mode `0600`, written by one task with `no_log`. `podman secret create --replace` "does not change secrets within existing containers, only newly created containers" ([podman-secret-create](https://github.com/containers/podman/blob/v5.4.2/docs/source/markdown/podman-secret-create.1.md)), so an idempotent update would need several tasks per secret; a root-only file gives the same protection inside the guest.
- Each guest that runs Podman is an unprivileged LXC container with `nesting`; `keyctl` is not needed (container 310, and container 2030 since 2026-12-05).

## Consequences

- At each Immich release, changes to the official `docker-compose.yml` are ported to the Quadlet units by hand.
- A container killed while restarting can leave its port forwarding rules behind, which sends traffic to an address that no longer exists ([note](../notes/podman-stale-port-rules.md)).
- Backing out: install Docker in the guest, translate the units to a compose file, and remove the units from `/etc/containers/systemd`. Data stays on the mount points.
