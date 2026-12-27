# 13. Photo library migration

Date: 2026-12-06

Status: Accepted; container 2030 is replaced by virtual machine 2025 in [ADR 21](0021-fedora-virtual-machines.md), and machine learning is on since [ADR 22](0022-photo-library-machine-learning.md)

## Context

The family photo library runs on Immich. Before this decision it ran in container 300, created by hand with a community script: Fedora, Podman with Quadlet, the server image on the moving tag `v3`, and Traefik discovering services through the Podman socket. Container 300 had itself replaced the virtual machine 1000. The library holds about 146 GiB of originals on `zfs-bulk` and about 9 GiB of database, thumbnails and transcoded videos on `zfs-fast`. Both guests were backed up nightly to Proxmox Backup Server on another device; there is no copy outside the home.

The GPU (`/dev/dri`) is passed to container 300 for future hardware transcoding, and container 310 (media) uses it too. Machine learning is off: no machine learning server is configured.

This serves the first purpose, running the homelab: the most valuable data moves under this repository, with a tested restore.

## Options considered

### Guest

- **Adopt container 300** with `tofu import` and Ansible. Strongest argument: no data to move, the smallest change. Rejected: Fedora and a script-made container are outside [ADR 10](0010-guest-conventions.md).
- **New Debian 13 virtual machine.** Strongest argument: the setup Immich recommends ([requirements](https://docs.immich.app/install/requirements)). Rejected: the whole GPU would go to the virtual machine and no longer be shared with container 310.
- **New Debian 13 LXC container**, following ADR 10. Strongest argument: the same model as the mail relay, and the GPU can still be shared. Chosen. Immich discourages Docker in LXC, but the previous instance already ran in LXC; the runtime is decided in [ADR 12](0012-podman-with-quadlet.md).

### Moving the data

- **Copy the files and keep container 300 stopped** until the new guest passes a restore test. Strongest argument: the old guest stays intact as the way back. Chosen.
- **Reassign the volumes to the new guest.** Strongest argument: no copy. Rejected: no way back.

### Restoring the database

- **Immich's own restore**: copy the data folders, then choose "Restore from backup" on the welcome screen of the new instance, with a database dump taken just before stopping the old one ([backup and restore](https://docs.immich.app/administration/backup-and-restore)). Strongest argument: the path Immich documents, with storage integrity checks, and the same path a real disaster recovery would take. Chosen.
- **Copy the PostgreSQL data folder while stopped.** Strongest argument: both guests use the same image digest and folder layout, and PostgreSQL supports a [file system level backup](https://www.postgresql.org/docs/14/backup-file.html) of a stopped server. Rejected: not the path Immich documents.

### Reverse proxy

- **Traefik with the file provider only.** Strongest argument: Traefik gets no access to the Podman socket, which would give it control of every container. Chosen.
- **Traefik with the Podman socket and container labels**, as in container 300. Strongest argument: new services are discovered automatically. Rejected: one service needs one router.
- **A central reverse proxy for all services.** Rejected: there is no second web service yet.

### Name

- **`photos.server.internal.marcobonomi.com`**, named after the service as ADR 10 requires. Chosen. The old name `immich.` was served as an alias during the migration, then dropped by the user.

## Decision

- Container 2030, unprivileged, `nesting` only, `protection` on, `prevent_destroy` in code. Root disk 8 GiB; mount points of 20 GiB on `zfs-fast` (`/mnt/ssd`: database, thumbnails, transcoded videos, profile pictures) and 250 GiB on `zfs-bulk` (`/mnt/hdd`: originals and database dumps), both with `backup = true`. Static address `10.20.0.30`.
- Immich `v3.4.1`, pinned by tag and digest like PostgreSQL, Valkey and Traefik.
- Two Podman networks: `proxy` for Traefik and the server, and `immich`, internal, for the server, PostgreSQL and Valkey. Only ports 80 and 443 are published.
- `NoNewPrivileges` on every container; Traefik also runs with a read-only file system and only `CAP_NET_BIND_SERVICE`.
- Let's Encrypt certificates through the DNS-01 challenge on Cloudflare, with a new token holding only Zone, DNS, Edit on the zone. The token, the database password and the ACME email are stored in `ansible/secrets.sops.yaml`.

## Consequences

- Tested on 2026-12-06: the nightly backup of container 2030 restored to a temporary container in 38 minutes for 159.5 GiB, and its file and asset counts matched the live guest apart from one photo uploaded after the backup ([note](../notes/restore-container-from-pbs.md)).
- Growing a mount point beyond its size needs `pct resize` first: changing `size` in code makes the provider recreate the container, which `prevent_destroy` blocks.
- Files copied from container 300 keep their old owner, user 1000; Immich runs as root and reads and writes them.
- Guests with a static address get no name from the router's DHCP, so `photos.` does not resolve on the network yet. Where internal names live is decided separately.
- Hardware transcoding needs the GPU devices added to the container; not done yet.
- There is no copy of the photos outside the home.
- Backing out: stop container 2030 and restore container 300 from its last backup (2026-12-05).
