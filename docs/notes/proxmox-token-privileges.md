# Proxmox token privileges

Privileges of the OpenTofu token `tofu@pve!homelab` ([ADR 6](../adr/0006-opentofu-for-proxmox.md)), with Proxmox VE 9.2. They are set by hand on the node, before the first `tofu apply`.

```sh
pveum pool add tofu --comment "Guests managed by OpenTofu"
pveum role add TofuGuests --privs "VM.Allocate,VM.Config.CPU,VM.Config.Cloudinit,VM.Config.Disk,VM.Config.HWType,VM.Config.Memory,VM.Config.Network,VM.Config.Options,VM.PowerMgmt"
pveum role add TofuDisks --privs "Datastore.AllocateSpace"
pveum role add TofuTemplates --privs "Datastore.AllocateTemplate"
pveum role add TofuDownload --privs "Sys.AccessNetwork"
pveum role add TofuBridge --privs "SDN.Use"
pveum acl modify /pool/tofu --roles TofuGuests --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /storage/zfs-fast --roles TofuDisks --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /storage/zfs-bulk --roles TofuDisks --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /storage/assets --roles TofuTemplates --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /nodes/pve01 --roles TofuDownload --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /sdn/zones/localnetwork/vmbr0 --roles TofuBridge --users tofu@pve --tokens 'tofu@pve!homelab'
for p in /pool/tofu /storage/zfs-fast /storage/zfs-bulk /storage/assets /nodes/pve01 /sdn/zones/localnetwork/vmbr0; do pveum acl modify "$p" --roles PVEAuditor --users tofu@pve --tokens 'tofu@pve!homelab'; done
pveum user token permissions tofu@pve homelab
```

For the backup job and the Proxmox Backup Server storage ([ADR 20](../adr/0020-backup-job-and-storage-in-opentofu.md)):

```sh
pveum role add TofuBackupJobs --privs "Sys.Modify"
pveum role add TofuStorage --privs "Datastore.Allocate"
pveum acl modify / --roles TofuBackupJobs --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /storage --roles TofuStorage --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /storage --roles PVEAuditor --users tofu@pve --tokens 'tofu@pve!homelab'
```

For Home Assistant OS ([ADR 24](../adr/0024-home-assistant-os.md)), which is imported from an OVA and uses a USB adapter:

```sh
pvesm set assets --content snippets,vztmpl,iso,import,images
pveum acl modify /storage/assets --roles TofuDisks --users tofu@pve --tokens 'tofu@pve!homelab'
pveum acl modify /mapping/usb --roles TofuMappings,PVEAuditor --users tofu@pve --tokens 'tofu@pve!homelab'
```

The role `TofuMappings` comes from the [GPU note](gpu-virtual-functions.md).

To delete files from `assets`, such as an image that is no longer used:

```sh
pveum acl modify /storage/assets --roles TofuStorage --users tofu@pve --tokens 'tofu@pve!homelab'
```

- **Importing a disk from an OVA needs space on the storage that holds it.** Proxmox VE extracts the disk there first, which needs the content type `images` and `Datastore.AllocateSpace` ([source](https://github.com/proxmox/qemu-server/blob/master/src/PVE/API2/Qemu.pm)).
- **Deleting an image or a template needs `Datastore.Allocate`** ([source](https://github.com/proxmox/pve-storage/blob/master/src/PVE/API2/Storage/Content.pm)). The token has it on `/storage`, but `/storage/assets` has its own roles, which replace the inherited ones. The first deletion failed with a 403 on 2026-12-28.
- **A token can attach a USB device only through a mapping.** Naming the device directly is reserved to `root@pam` ([source](https://github.com/proxmox/qemu-server/blob/master/src/PVE/API2/Qemu.pm)). With these roles the token can attach any USB device of `pve01` to its virtual machines.
- **A role on a deeper path replaces the inherited ones.** An ACL on a path overrides what the path inherits from above ([pveum](https://pve.proxmox.com/pve-docs/pveum.1.html)). Without `PVEAuditor` on each path, the token lost `VM.Audit` on its own pool.
- **A privilege-separated token needs every ACL twice.** It holds only the permissions that both the user and the token have, so the user and the token get the same roles.
- **The pool keeps existing guests out of reach.** Every guest in the pool inherits the permissions on `/pool/tofu`, and guests outside the pool keep only the read-only `PVEAuditor` from `/`.
- **Virtual machines need `VM.Config.HWType` and `VM.Config.Cloudinit`.** Containers do not: the first covers the SCSI controller and the serial port, the second the user and SSH keys passed to cloud-init ([source](https://github.com/proxmox/qemu-server/blob/master/src/PVE/API2/Qemu.pm)).
- **Downloading a template needs `Sys.AccessNetwork`, not `Sys.Modify`.** The provider docs ask for `Sys.Audit` and `Sys.Modify`, but the `download-url` API accepts `Sys.AccessNetwork` on the node instead ([API viewer](https://pve.proxmox.com/pve-docs/api-viewer/index.html#/nodes/{node}/storage/{storage}/download-url)). Tested with provider `0.122.0`.
- **In bash, `!` inside double quotes triggers history expansion**, so the token ID goes in single quotes.
