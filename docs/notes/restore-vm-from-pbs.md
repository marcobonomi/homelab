# Restore a virtual machine from Proxmox Backup Server

Tested on 2026-12-27 with the nightly backup of virtual machine 2040 ([ADR 21](../adr/0021-fedora-virtual-machines.md)), restored to the temporary ID 9040. On `pve01`:

```sh
pvesm list pbs --vmid 2040
qmrestore pbs:backup/vm/2040/<time> 9040 --unique 1 --storage zfs-fast
qm set 9040 --name finance-restore --onboot 0 --protection 0
qm start 9040
qm guest cmd 9040 network-get-interfaces
```

- **`--unique 1` gives the copy a new MAC address.** It gets an address from the DHCP pool instead of the reservation, so it runs next to the original.
- **`--storage` puts every disk on one storage.** A guest with disks on `zfs-fast` and `zfs-bulk` needs a disk moved afterwards.
- **cloud-init treats the copy as a new machine.** It creates new SSH host keys and writes the network profile again, which turns IPv6 back on. After a real restore, update `ssh/known_hosts` if the keys changed, and run the playbook.
- **A real restore must keep the ID and the MAC address**, so that the reservation and the OpenTofu state still match. This was not tested.
- **Checks:** Wealthfolio healthy and served over HTTPS, `integrity_check` passed, and the same file checksums and number of rows as the live guest. Restoring 12 GiB of mostly empty disks took 12 seconds.
