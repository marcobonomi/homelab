# Proxmox Backup Server token for Proxmox VE

`pve01` writes its backups to the datastore `nvme` on Proxmox Backup Server 4.2 with the API token `pve01@pbs!backup`, which has only the role `DatastoreBackup`. Set by hand on 2026-12-12. Before that, `pve01` used `root@pam`, with its password stored on the node; that password was changed after the switch.

On Proxmox Backup Server:

```sh
proxmox-backup-manager user create pve01@pbs
proxmox-backup-manager user generate-token pve01@pbs backup
proxmox-backup-manager acl update /datastore/nvme DatastoreBackup --auth-id pve01@pbs
proxmox-backup-manager acl update /datastore/nvme DatastoreBackup --auth-id 'pve01@pbs!backup'
proxmox-backup-manager user permissions 'pve01@pbs!backup' --path /datastore/nvme
read -rsp 'root@pam password: ' PBS_PASSWORD; export PBS_PASSWORD; echo
proxmox-backup-client change-owner ct/2030 'pve01@pbs!backup' --repository nvme
unset PBS_PASSWORD
```

On `pve01`, with the fingerprint of the `pbs` storage in `/etc/pve/storage.cfg`:

```sh
read -rsp 'token secret: ' S; echo
pvesm scan pbs 10.40.0.30 'pve01@pbs!backup' --password "$S" --fingerprint <fingerprint>
pvesm set pbs --username 'pve01@pbs!backup' --password "$S"
unset S
vzdump 2015 --storage pbs --mode snapshot
```

- **The token can add backups but not delete them.** Its only privilege is `Datastore.Backup`; deleting snapshots needs `Datastore.Prune` ([user management](https://pbs.proxmox.com/docs/user-management.html)). Retention therefore has to run on Proxmox Backup Server, not from `pve01`.
- **The user needs the ACL as well as the token.** A token "can never do more than their corresponding user".
- **A backup group keeps the owner that created it**, and another owner cannot back up into it ([backup client](https://pbs.proxmox.com/docs/backup-client.html)). `change-owner` moved the groups of the guests that still exist to the token; the groups of removed guests stay with `root@pam`, out of the token's reach. The first backup after the switch was incremental on the previous snapshot.
- **The first `change-owner` failed with `Error: client error (SendRequest)`**, right after the prompt to accept the server's certificate fingerprint. Run again, it worked. Cause not verified.
- **`pvesm scan pbs` tests the token without changing the storage.** It listed `nvme` before `pvesm set` replaced the credentials.
- **`read -s` keeps passwords out of the shell history.** `proxmox-backup-client` reads `PBS_PASSWORD`, which also accepts a token secret.
