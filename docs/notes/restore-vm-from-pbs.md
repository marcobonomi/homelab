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

## Home Assistant OS

Tested on 2026-12-28 with virtual machine 2020 ([ADR 24](../adr/0024-home-assistant-os.md)), restored to the temporary ID 9020:

```sh
qmrestore pbs:backup/vm/2020/<time> 9020 --unique 1 --storage zfs-fast
qm set 9020 --name haos-restore --onboot 0 --protection 0 --delete net0,usb0
qm config 9020 | grep -E '^(net|usb)[0-9]' && echo "STOP: not isolated" || qm start 9020
```

- **The copy must run without network and without the Zigbee adapter.** Otherwise two Home Assistants control the same devices, and the copy of Zigbee2MQTT takes the adapter.
- **Checks go through the guest agent**, because the copy has no network: `qm guest exec 9020 -- sh -c '<command>'`. The database is read with `python3` in the container `homeassistant`.
- **Zigbee2MQTT does not run in the copy**, because it has no adapter. After a real restore of an older backup, read [how to restore the Zigbee network](zigbee-network-restore.md) first if it does not start.
- **Checks:** same checksums of `configuration.yaml`, `automations.yaml` and the Zigbee2MQTT configuration, same Zigbee devices, `quick_check` passed, and HTTPS answered. Restoring 32 GiB took 33 seconds.
