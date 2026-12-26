# 18. UniFi with OpenTofu

Date: 2026-12-26

Status: Accepted

## Context

The network runs on a UniFi Cloud Gateway Ultra with UniFi Network 11.1.61 and was configured by hand in the UniFi UI. The roadmap describes the network as code with OpenTofu, which [ADR 6](0006-opentofu-for-proxmox.md) already adopted, so this adds a provider and not a new tool.

This serves the first purpose, running the homelab, and the third, showing how the network is designed.

The roadmap places the network after the backups and the host configuration. It was done first because the internet line changes in a few days: the configuration around the new line is to be managed with OpenTofu, and the migration tracked in this repository.

## Options considered

### Provider

Stars and releases checked on GitHub on 2026-12-26. No provider published by Ubiquiti was found.

- **[`ubiquiti-community/unifi`](https://github.com/ubiquiti-community/terraform-provider-unifi)** (182 stars). Strongest argument: the most used of the maintained providers, and it covers networks, zone-based firewall, port forwards, DNS, clients and Wi-Fi. Chosen.
- **[`BadgerOps/unifi`](https://github.com/BadgerOps/terraform-provider-unifi)** (13 stars). Strongest argument: most resources use the official Integration API. Rejected: niche.
- **[`filipowm/unifi`](https://github.com/filipowm/terraform-provider-unifi)** (70 stars). Strongest argument: a 1.x release. Rejected: no commit on its main branch since its July 2026 release.
- **[`paultyng/unifi`](https://github.com/paultyng/terraform-provider-unifi)** (580 stars). Strongest argument: the most stars. Rejected: archived.

### Existing configuration

- **Import it.** Strongest argument: the live network does not change, and a plan without changes proves that the code matches it. Chosen.
- **Recreate it from code.** Strongest argument: it would test a rebuild. Rejected: it interrupts the network, including the management access.

### API key

- **Site Admin.** Strongest argument: no manual step before an apply. Chosen after the import: every new host needs a fixed address and a DNS name, so writes are frequent.
- **Read-only by default.** Strongest argument: a wrong apply cannot change the network. Used for the import, with the role of the local admin `tofu` raised only for an apply that writes. Rejected afterwards for the reason above.

### MAC addresses in firewall policies

- **Sensitive variables from SOPS.** Strongest argument: the policies keep working exactly as they do now. Chosen.
- **Match by IP address.** Strongest argument: no identifier to encrypt. Rejected for the import: it changes live policies, and two of them also apply to IPv6.

### WAN

- **Outside OpenTofu, with the configuration around it inside.** Strongest argument: a wrong apply cannot cut the internet access, nor the remote access that recovers from a mistake. Chosen.
- **In OpenTofu.** Strongest argument: a more complete description of the network and of the line change. Rejected for the reason above, and because a new console needs its WAN before OpenTofu can run.

## Decision

- Provider `ubiquiti-community/unifi` `0.70.1`, public for two weeks as ADR 6 requires.
- OpenTofu manages the networks, the firewall zones with networks, the custom firewall policies and their address group, the port forwards, the local DNS records, the DHCP reservations that other code relies on, the IOT Wi-Fi network, mDNS, Teleport and UPnP.
- The changes around the new line, such as routing rules, DHCP reservations and port forwards, follow in separate pull requests.
- The UniFi UI manages the rest: the WANs and dynamic DNS, the main Wi-Fi network, the switch ports, the other DHCP reservations and settings, UniFi OS and its admins.
- MAC addresses, SSIDs and passphrases are in `tofu/secrets.sops.yaml`. The Wi-Fi passphrase uses a write-only argument, so it is not in the state.
- Networks, zones, Wi-Fi and the management access policy have `prevent_destroy`.

## Consequences

- Tested on 2026-12-26: every import planned no changes, and so did the plan after each apply.
- Not tested: creating this configuration on a new console. After a reset, the console backup is the way to restore; it is downloaded by hand and kept outside the console.
- A wrong apply, or a leak of the key, can change the firewall and cut the management access. `make apply` does not ask for confirmation, so the plan is read before every apply. The way back in is the remote access of UniFi, which does not depend on OpenTofu.
- The provider cannot order firewall policies, so `depends_on` creates the DNS exception before the policy that blocks the gateway.
- The provider reads `all` as the port forward interface but rejects it in code, so that attribute is ignored.
- A known provider bug affects the creation of [networks with DHCP DNS servers](https://github.com/ubiquiti-community/terraform-provider-unifi/issues/814). The code sets the AP group of the IOT Wi-Fi network because of [another one](https://github.com/ubiquiti-community/terraform-provider-unifi/issues/806).
- The Wi-Fi passphrase is a write-only argument, so OpenTofu does not detect a wrong value in SOPS.
- Maintenance: UniFi Network updates itself weekly, so an apply always follows a fresh plan.
- Backing out: remove the `unifi_*` resources from the state with `tofu state rm`, which leaves the network as it is, delete their code, variables and provider, then delete the `tofu` admin.
