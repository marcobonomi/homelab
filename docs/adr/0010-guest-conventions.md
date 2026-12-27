# 10. Guest conventions

Date: 2026-12-01

Status: Accepted; the operating system and the address of new guests are amended by [ADR 21](0021-fedora-virtual-machines.md)

## Context

The mail relay ([ADR 9](0009-outbound-mail-relay.md)) is the first guest created by this repository. Conventions are set only for what it needs, and extended when the next guests arrive, instead of guessed in advance.

This serves the first purpose, running the homelab: guests built the same way are easier to maintain after months away.

## Options considered

### Operating system

- **Debian 13** (`debian-13-standard` template). Strongest argument: the same base as Proxmox VE and the dev container, and widely used. Chosen.
- **Alpine.** Strongest argument: a much smaller image. Rejected: musl and OpenRC are one more thing to learn.

### VMID

- **VLAN ID followed by the last octet of the IP address**, for example `2015` for `10.20.0.15` on VLAN 20. Strongest argument: unique as long as the address is unique, and the ID shows network and address. Chosen. Changing a guest's address means recreating it.

### IPv6

The server VLAN advertises IPv6, so a guest gets a SLAAC address unless IPv6 is disabled inside it.

- **Disable IPv6 inside the guest** with `sysctl`. Strongest argument: `sshd` also listens on IPv6, and the firewall policy for IPv6 is not yet described in this repository. Chosen until the network milestone, where IPv6 is decided at the network level.
- **Accept the SLAAC address.** Strongest argument: no extra configuration, and the address is a ULA, not reachable from the Internet.

## Decision

- Operating system: Debian 13. Applies to LXC containers; the operating system for virtual machines is decided with the first one.
- VMID: VLAN ID and last octet of the IPv4 address.
- Names: `<host>.<zone>.internal.marcobonomi.com`, where the zone names the VLAN (`mgmt`, `server`). The host is named after the service, not the software.
- Storage: LXC templates on `assets`, root disks on `zfs-fast`, large data on `zfs-bulk`.
- Network: static IPv4 address set in code, VLAN tag on the VLAN-aware bridge `vmbr0`, the VLAN gateway as DNS server; IPv6 disabled inside the guest.
- Resources: start at the minimum the service needs and raise it when needed.

## Consequences

- Backing out: conventions apply only to guests created by this repository; changing one affects the guests created after the change.
