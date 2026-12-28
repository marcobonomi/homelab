# 24. Home Assistant OS in a virtual machine

Date: 2026-12-28

Status: Accepted; virtual machine 1100 was deleted on 2026-12-28

## Context

Home automation runs on Home Assistant OS, with the apps Zigbee2MQTT, Mosquitto, Matter Server and Let's Encrypt, in virtual machine 1100. That machine was created by hand, so this repository could not rebuild it: only its DHCP reservation and firewall policies were in code. A USB Zigbee adapter is passed through to it.

This serves the first purpose, running the homelab.

## Options considered

### Platform

- **Home Assistant OS in a new virtual machine.** Strongest argument: restoring a Home Assistant backup [reinstalls the apps](https://www.home-assistant.io/common-tasks/general/backups/) with their data. Chosen for that reason.
- **Home Assistant in a container on a Fedora virtual machine**, as in [ADR 21](0021-fedora-virtual-machines.md). Strongest argument: Ansible and Renovate would manage its version and configuration, as for the other guests. Rejected: Zigbee2MQTT, Mosquitto and Matter Server would be three more containers to maintain here.
- **Importing virtual machine 1100.** Strongest argument: no data to move. Rejected: creating the machine from the code proves that it can be rebuilt.

### Disk image

Home Assistant OS publishes a compressed `.qcow2.xz` and an uncompressed `.ova`. Proxmox VE [does not decompress images to import](https://github.com/proxmox/pve-storage/blob/master/src/PVE/API2/Storage/Status.pm).

- **The `.ova`.** Strongest argument: it is imported through the API, as the Fedora image is. Chosen for that reason. Proxmox VE extracts the disk first, so `assets` also holds `images`.
- **The `.qcow2.xz`.** Strongest argument: the format the provider [documents](https://github.com/bpg/terraform-provider-proxmox/blob/v0.127.0/docs/guides/cloud-image.md). Rejected: it needs SSH access from the provider to `pve01`.

### MAC address

- **The address of virtual machine 1100, from SOPS.** Strongest argument: the reservation and the firewall policies that match it apply to whichever of the two machines runs, so going back means stopping one and starting the other. Chosen for that reason.
- **A generated address**, as in ADR 21. Strongest argument: the same method as every other guest. Rejected: going back would need a change in UniFi.

### Address

- **`10.20.0.20`, virtual machine 2020.** Strongest argument: the machine is created now, and changing its address later means creating it again. Chosen: the user prefers a low, tidy number.
- **`10.20.0.110`, virtual machine 2110.** Strongest argument: nothing to change in UniFi, NetBird or the devices. Rejected for the reason above.

## Decision

- Virtual machine 2020, in `tofu/pve01_haos.tf`, outside the module `fedora_vm`: it needs [UEFI without Secure Boot](https://www.home-assistant.io/installation/linux/) and has no cloud-init.
- One disk holds the system and the data, so the machine has `protection` on and `prevent_destroy` in code.
- The name stays `homeassistant.server.internal.marcobonomi.com`, so the clients and the certificate do not change.
- The Zigbee adapter is attached through a resource mapping, the only way an API token can do it ([note](../notes/proxmox-token-privileges.md)).
- Users, integrations, automations and apps are not in this repository. They come from the Home Assistant backup, whose encryption key must be kept in the password manager.

## Consequences

- Moved on 2026-12-28 with a Home Assistant backup restored during onboarding. The next plan showed no changes.
- Zigbee2MQTT did not start after the restore and erased the network stored on the adapter. It was recovered from its own backup, without pairing the devices again ([note](../notes/zigbee-network-restore.md)).
- The version in the code is used only at creation: Home Assistant OS, Home Assistant and the apps are updated from their interface.
- Virtual machines 1100 and 2020 share the MAC address and the Zigbee adapter, so they must never run at the same time.
- Tested on 2026-12-28: a backup of virtual machine 2020 restored to a temporary one without network and Zigbee adapter, with the same configuration files, automations and Zigbee devices, a history database that passes `quick_check`, and Home Assistant served over HTTPS ([note](../notes/restore-vm-from-pbs.md)). Zigbee2MQTT and Matter Server were not tested in the copy.
- The nightly backup is consistent: Home Assistant OS [freezes Home Assistant](https://github.com/home-assistant/operating-system/blob/18.4/buildroot-external/rootfs-overlay/usr/libexec/haos-freeze-hook) when the guest agent freezes the file system.
- Home Assistant also makes a daily encrypted backup on its own disk, which the nightly backup copies.
- The Let's Encrypt app [does not renew by itself](https://github.com/home-assistant/addons/blob/master/letsencrypt/DOCS.md). An automation in Home Assistant restarts it every Sunday, then restarts Home Assistant to load the certificate.
- The reservation, the DNS record and the firewall policy of the old password manager are gone, because it had the address `10.20.0.20`. Going back to virtual machine 200 now needs a new address ([ADR 23](0023-password-manager.md)).
- Virtual machine 1100 stays, stopped, with the data of the day of the move.
- Backing out: stop virtual machine 2020 and start 1100. It gets the same address and name. Its Zigbee2MQTT finds an adapter that has changed since, so follow the note before starting it.
