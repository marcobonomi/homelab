# 20. Backup job and storage in OpenTofu

Date: 2026-12-12

Status: Accepted

## Context

The nightly backup job of `pve01` and its Proxmox Backup Server storage were created by hand, so the rebuild test of the README did not cover them. The storage now authenticates with the token `pve01@pbs!backup` ([note](../notes/pbs-backup-token.md)) and encrypts with a key that has a copy in the password manager.

The Proxmox VE API schema sets the price of managing them ([API viewer](https://pve.proxmox.com/pve-docs/api-viewer/)):

- The backup job needs `Sys.Audit` on `/` to read and `Sys.Modify` on `/` to change. `Sys.Modify` is described as "create/modify/remove node network parameters" ([pveum](https://pve.proxmox.com/pve-docs/chapter-pveum.html)).
- The storage needs `Datastore.Allocate` on `/storage/pbs` to read, and on `/storage` to change: "create/modify/remove a datastore and delete volumes".

This serves the first purpose, running the homelab.

## Options considered

### What OpenTofu manages

- **The backup job and the storage.** Strongest argument: with this repository, the encryption key and the backups, the backup setup comes back with `tofu apply`. Chosen for that reason.
- **The backup job only.** Strongest argument: the policy goes into code, while the storage, mostly credentials and the key, stays by hand. Rejected: the storage would still be rebuilt by hand.
- **Neither, with the commands in a note.** Strongest argument: no new privilege for the token, the smallest option. Rejected: the rebuild would depend on commands typed by hand.

### Password and encryption key

Proxmox VE returns neither value, and the provider replaces the storage when either changes ([source](https://github.com/bpg/terraform-provider-proxmox/blob/v0.122.0/fwprovider/storage/resource_pbs.go)). Removing a storage also deletes its key file ([docs](https://pve.proxmox.com/pve-docs/chapter-pvesm.html)).

- **Let a change replace the storage.** Strongest argument: the backups on Proxmox Backup Server are untouched; only the definition and the key file on `pve01` are removed, and creation writes the key back from SOPS. Chosen for that reason.
- **`ignore_changes` on both, with rotation by hand through `pvesm set`.** Strongest argument: the key file never leaves `pve01`, and a failed creation cannot leave the host without it.

## Decision

- `tofu/pve01_backup.tf` holds `proxmox_backup_job.nightly` and `proxmox_storage_pbs.pbs`, imported on 2026-12-12.
- The token secret and the encryption key come from `tofu/secrets.sops.yaml`, as `TF_VAR_pbs_token_secret` and `TF_VAR_pbs_encryption_key`.
- The token `tofu@pve!homelab` gains `Sys.Modify` on `/` and `Datastore.Allocate` on `/storage` ([note](../notes/proxmox-token-privileges.md)).

## Consequences

- Tested on 2026-12-12: the first apply replaced the storage; the key fingerprint in `storage.cfg` was unchanged, a test backup was encrypted with the same key and incremental on the previous snapshot, and the next plan showed no changes.
- The token can now change the network of `pve01` and remove any storage. A leak of the token, or a wrong plan applied, reaches the management network and every storage definition.
- The encrypted state holds the token secret and the encryption key, under the passphrase in SOPS.
- Before an apply that replaces the storage, copy `/etc/pve/priv/storage/pbs.enc` on `pve01`; if creation fails, restore it with `pvesm set pbs --encryption-key <file>`.
- Retention stays on Proxmox Backup Server, outside this repository ([note](../notes/proxmox-backup-server-host.md)).
- Backing out: `tofu state rm` for both resources, which leaves them on `pve01`, then remove the two roles from the token.
