# Restore a container from Proxmox Backup Server

Tested on 2026-12-06 with the nightly backup of container 2030 ([ADR 13](../adr/0013-photo-library-migration.md)), restored to the temporary ID 9030 and then destroyed.

```sh
systemd-run --unit=restore-9030 pct restore 9030 pbs:backup/ct/2030/<time> --unique 1 \
  --rootfs zfs-fast:8 --mp0 zfs-fast:20,mp=/mnt/ssd,backup=1 --mp1 zfs-bulk:250,mp=/mnt/hdd,backup=1
journalctl -fu restore-9030
pct set 9030 --delete net0 --onboot 0 --protection 0
```

- **Without `--rootfs`, every volume goes to one storage**, given by `--storage`, whose default is `local` ([pct](https://pve.proxmox.com/pve-docs/chapter-pct.html)). With `--rootfs` and `--mpX`, each volume gets its own storage and the files are placed by path.
- **`systemd-run` keeps the restore running** when the web shell closes. The restore took 38 minutes for 159.5 GiB, about 70 MiB/s.
- **The restored configuration keeps the static address, `onboot` and `protection`.** Removing `net0` before the first start avoids two guests on the same address.
- **The backups are encrypted with a key kept on `pve01`, with a copy in the password manager.** Its fingerprint is in the `encryption-key` line of the `pbs` storage in `/etc/pve/storage.cfg`. Restoring after losing the host needs that copy.
- **Checks:** all containers healthy, then the number of files on the mount points and of rows in the `asset` table compared with the live guest.
