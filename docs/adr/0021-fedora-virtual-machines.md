# 21. Fedora virtual machines for the guests

Date: 2026-12-27

Status: Accepted; the photo library uses the GPU since [ADR 22](0022-photo-library-machine-learning.md), and Home Assistant OS is an exception since [ADR 24](0024-home-assistant-os.md); containers 2030 and 2035 were deleted on 2026-12-28

## Context

After restarts of Traefik, the published ports of containers 2030 and 2035 stopped working. The cause is a bug of Podman before 6.0 in unprivileged LXC containers ([note](../notes/podman-stale-port-rules.md)), so the platform chosen in [ADR 12](0012-podman-with-quadlet.md) breaks in normal use.

[ADR 10](0010-guest-conventions.md) left the operating system of virtual machines to the first one. Personal finance ([ADR 14](0014-personal-finance.md)) is that one: it has 4 GB of data and is easy to move back.

This serves the first purpose, running the homelab, and the second: the user wants to learn Fedora, Podman and SELinux.

## Options considered

### Platform

- **One virtual machine per service.** Strongest argument: root is not in a user namespace, so the bug cannot occur, with any version of Podman. Chosen.
- **LXC on Debian, with a Quadlet drop-in that sets `XDG_RUNTIME_DIR=/run`.** Strongest argument: one small file and no migration. Rejected: the user wants a permanent solution, not a workaround to carry along.
- **LXC with `Network=host`.** Strongest argument: Podman creates neither a network namespace nor rules. Rejected: the containers of a guest are no longer isolated from each other.
- **LXC with a distribution that has Podman 6.** Strongest argument: the bug is fixed and the memory cost stays that of a container. Rejected: a virtual machine removes the cause instead of depending on the version.

### Operating system

- **Fedora 45.** Strongest argument: Podman 6.2.1 and SELinux in enforcing mode, which the user wants to learn. Chosen for that reason. The image also downloads from a nearby mirror.
- **Debian 13.** Strongest argument: [three years of full support and two of LTS](https://wiki.debian.org/LTS), against [about 13 months](https://docs.fedoraproject.org/en-US/releases/lifecycle/) for Fedora, and the Ansible role already existed. In a virtual machine its Podman 5.4.2 does not have the bug. Rejected: less to learn.
- **Fedora CoreOS.** Strongest argument: atomic updates with rollback. Rejected: it has no Python for Ansible, and its configuration is applied only at the first boot.

### Address

- **DHCP with a reservation in UniFi.** Strongest argument: the MAC address, the IP address and the DNS name are in one resource, `unifi_client`. Chosen for that reason.
- **Static address in code**, as in ADR 10. Strongest argument: the guest starts with the right address even when the gateway is down. Rejected: the address and the DNS name are in two resources.

## Decision

- Every guest of this repository is a Fedora virtual machine, created by the module `tofu/modules/fedora_vm`.
- The system is on `scsi0`; data disks follow from `scsi1` and are mounted by the role `data_disk`. A virtual machine with data disks has `protection` on and `prevent_destroy` in code.
- OpenTofu generates the MAC address with `random_bytes` and creates the reservation before the virtual machine, so the first boot gets the right address. The MAC address is only in the encrypted state. VMIDs follow ADR 10.
- `dnf5 automatic` installs all updates daily and reboots when they need it.
- Volumes of the containers use `:Z`, which gives the files the SELinux label of their container. The photo library has about 98,000 files, so its directories get the type `container_file_t` from Ansible instead, and Podman does not check every file at each start.
- The mail relay is virtual machine 2015 (`10.20.0.15`, as before), the photo library 2025 (`10.20.0.25`) and personal finance 2040 (`10.20.0.40`). Containers 2030 and 2035 stay, stopped, with the data of the day of the move.
- The photo library runs without the GPU, as it did in container 2030.

## Consequences

- Tested on 2026-12-27: three restarts of Traefik left no stale rule; after a reboot the data disk was mounted again and the services started; the files copied from container 2035 have the same checksums, and the database passes `integrity_check`.
- Tested on 2026-12-27: the nightly backup of virtual machine 2040 restored to a temporary one, with the same files and number of rows as the live guest ([note](../notes/restore-vm-from-pbs.md)). The financial data had been moved before this test, against the principle in the README; container 2035 kept a copy.
- Fedora 45 is supported until [2027-12-08](https://bodhi.fedoraproject.org/releases/F45): each virtual machine needs a release upgrade about once a year.
- The role `base` supports Fedora only, so Ansible can no longer configure the stopped Debian containers.
- Tested on 2026-12-27: the relay delivered a mail from `pve01` through Cloudflare. The photo library has the same 27,896 assets as container 2030, and a random sample of 400 originals was readable. A restore of virtual machine 2025 has not been tested yet.
- A container keeps its files in ZFS datasets and a virtual machine needs block devices, so the disks could not be moved: the files were copied with `rsync`.
- UniFi refuses a reservation (`FixedIpAlreadyUsedByClient`) while it still lists another client as connected with that address. This happens when a guest is replaced at the same address: wait until the old one is offline.
- A virtual machine needs more memory than a container: 1.5 GB instead of 1 GB for finance, 5 GB instead of 4 GB for the photo library, 1 GB instead of 512 MB for the relay.
- A guest gets its address only if the gateway answers.
- NetworkManager turns IPv6 on again at boot, so the role `base` also disables it in the network profile.
- The `unifi` provider 0.70.1 fails when it updates a client whose MAC address differs from the stored one only in case, so the code passes it in lower case.
- Backing out: give the DNS name back to container 2030 or 2035 and start it, as long as it exists and no new data has been entered; later, create a Debian guest and copy the data disks to it. The relay has no data and can be created again from the commit before this one.
