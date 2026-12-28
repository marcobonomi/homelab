# 23. Password manager

Date: 2026-12-27

Status: Accepted; the reservation, DNS record and firewall policy of virtual machine 200 were removed with [ADR 24](0024-home-assistant-os.md), and the machine was deleted on 2026-12-28

## Context

The family password manager is Vaultwarden, with PostgreSQL and Traefik, in virtual machine 200. That machine runs AlmaLinux 10 with Podman and Quadlet and was created by hand, so this repository cannot rebuild it: only its DHCP reservation, DNS record and firewall policy are in code.

The password manager is also part of the recovery of the homelab: it holds a copy of the passphrase of the age key ([ADR 5](0005-secrets-with-sops-and-age.md)) and of the encryption key of the backups ([ADR 20](0020-backup-job-and-storage-in-opentofu.md)).

This serves the first purpose, running the homelab.

## Options considered

### Platform

- **A new Fedora virtual machine**, as in [ADR 21](0021-fedora-virtual-machines.md). Strongest argument: it reuses the module `fedora_vm` and the roles `base` and `data_disk`, and is rebuilt from this repository alone. Chosen.
- **Importing virtual machine 200.** Strongest argument: no data to move, and AlmaLinux 10 is supported [until 2035-05-31](https://endoflife.date/almalinux). Rejected: a second operating system to maintain, with its own OpenTofu resource, changes to the role `base`, and a template that is not in the repository.

### Database

- **PostgreSQL.** Strongest argument: the current database moves with a dump and a restore, without a conversion. Chosen. Version 17 is supported [until 2029-11-08](https://endoflife.date/postgresql).
- **SQLite.** Strongest argument: one file, and no database container to update. Rejected: the [Vaultwarden wiki](https://github.com/dani-garcia/vaultwarden/wiki) has no procedure to convert from PostgreSQL, and calls the opposite conversion [unsupported](https://github.com/dani-garcia/vaultwarden/wiki/Using-the-PostgreSQL-Backend).

### Name

- **`passwords`.** Strongest argument: [ADR 10](0010-guest-conventions.md) names a guest after its service, not its software. Chosen for that reason.
- **`vaultwarden`**, as before. Strongest argument: no client to set up again, and WebAuthn keys keep working, because they are [tied to the domain](https://github.com/dani-garcia/vaultwarden/blob/1.38.0/src/api/core/two_factor/webauthn.rs). Rejected: no account uses WebAuthn.

### Settings

- **Environment variables only, without the admin page.** Strongest argument: every setting is reviewed in this repository. Chosen.
- **The admin page.** Strongest argument: users can be managed from the browser. Rejected: it saves `config.json`, which [overrides the environment variables](https://github.com/dani-garcia/vaultwarden/wiki/Configuration-overview), so the repository would no longer describe the service.

## Decision

- Virtual machine 2045: address `10.20.0.45`, name `passwords.server.internal.marcobonomi.com`, one data disk on `zfs-fast` with the database and the attachments.
- Vaultwarden 1.38.0, PostgreSQL 17 and Traefik with Quadlet, as in [ADR 12](0012-podman-with-quadlet.md). The database is on an internal network that only Vaultwarden shares.
- Traefik gets its certificate as in [ADR 14](0014-personal-finance.md), with a Cloudflare token for this guest only.
- New accounts are created by invitation only.
- Mail goes through the relay, as planned in [ADR 9](0009-outbound-mail-relay.md).
- Virtual machine 200 stays in use until a backup of virtual machine 2045, with a copy of the real data, has been restored and checked.
- Recovery must work without the password manager: the USB copy of the age key and the passphrase on paper decrypt the SOPS files, which hold the token and the encryption key of the backups.

## Consequences

- Tested on 2026-12-27: a backup of virtual machine 2045 restored to a temporary one following the [restore note](../notes/restore-vm-from-pbs.md), with the same number of users, items and attachments, the same attachment checksums, a database that could be read in full, and Vaultwarden served over HTTPS.
- Moved on 2026-12-27, with Vaultwarden stopped on both sides: `pg_dump` into an empty database, and a copy of `attachments` and `rsa_key.pem`. `config.json` was left behind, because it overrides the environment variables.
- Every client must be set up again with the new address, and NetBird needs a resource with the new name, added by hand.
- Mail reaches only recipients verified on Cloudflare, invitations included.
- The backup is the nightly snapshot of the virtual machine. The database is on one disk, so a restored PostgreSQL [replays its log as after a crash](https://www.postgresql.org/docs/17/backup-file.html).
- Accounts created with Vaultwarden 1.38.0 need clients from version 2026.10.1 on ([release notes](https://github.com/dani-garcia/vaultwarden/releases/tag/1.38.0)).
- Removing a user or their second factor needs the admin page: set `ADMIN_TOKEN` for the time of the change and save no settings there.
- Renovate does not propose major versions of PostgreSQL, because they need a dump and a restore.
- Virtual machine 200 stays, stopped, with the data of the day of the move, and so do its reservation, DNS record and firewall policy.
- Backing out: start virtual machine 200 and point the clients to the old address. Passwords saved after the move must be exported from a client first.
