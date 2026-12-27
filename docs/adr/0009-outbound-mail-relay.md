# 9. Outbound mail relay

Date: 2026-12-01

Status: Accepted; mail from `pve01` is amended by [ADR 19](0019-host-mail-through-the-relay.md), and the guest by [ADR 21](0021-fedora-virtual-machines.md)

## Context

The homelab has no way to send mail. The Proxmox host `pve01` needs to send mail now; Vaultwarden, Home Assistant OS and NetBird will once this repository creates them. Mail goes to the user, family and friends.

A relay whose configuration is in this repository is stateless: losing its disk loses only the queue. It is the first guest created with OpenTofu.

This serves the first purpose, running the homelab, and the second, learning OpenTofu on a guest without data.

## Options considered

### Relay or direct sending

- **One relay for all services.** Strongest argument: one provider credential, a retry queue, and one place to change provider. Chosen, because it can be rebuilt from the repository.
- **Each service sends to the provider directly.** Strongest argument: no guest to maintain; the Proxmox SMTP target can send to the provider directly ([docs](https://pve.proxmox.com/pve-docs/chapter-notifications.html)). Rejected: one credential copy per service, and the Proxmox SMTP target does not queue or retry failed mail.

### Provider

Free tiers on 2026-12-01:

- **[Cloudflare Email Sending](https://developers.cloudflare.com/email-service/), Free plan.** Strongest argument: the domain is already on Cloudflare, and sending to verified destination addresses is free ([pricing](https://developers.cloudflare.com/email-service/platform/pricing/)). Chosen, because the domain is already there.
- **Cloudflare Workers Paid.** Strongest argument: any recipient, 3,000 mails per month included. Rejected: a monthly fee, while verified addresses are enough.
- **[Resend](https://resend.com/pricing).** Strongest argument: 3,000 mails per month and 100 per day to any recipient, with SMTP relay, and not in beta. Rejected: one more account and vendor. It is the fallback.
- **[SMTP2GO](https://www.smtp2go.com/pricing/)** (1,000 per month), **[Postmark](https://postmarkapp.com/pricing)** (100 per month) and **[Amazon SES](https://aws.amazon.com/ses/pricing/)** (no fixed free quota). Rejected: smaller free tiers, or an AWS account to manage.

### Software

- **Postfix.** Widely used, and it relays over implicit TLS with `smtp_tls_wrappermode` since Postfix 3.0 ([postconf.proto](https://github.com/vdukhovni/postfix/blob/master/postfix/proto/postconf.proto)). No alternative was evaluated.

### Who may relay

Postfix relays mail from any address in `mynetworks`. A relay open to every device could send mail as the domain, with valid SPF and DKIM, to the verified family addresses.

- **`mynetworks` with the IP address of each sender.** Strongest argument: the narrowest list, independent of what else shares the subnet. Chosen.
- **`mynetworks` with the senders' subnet.** Strongest argument: no change when a service is added. Rejected: it trusts every device in the subnet.
- **SMTP authentication per client.** Strongest argument: access by credential, not by address. Rejected: one credential per service and a SASL setup, more than this relay needs now.
- **No restriction in Postfix, filtering by the network firewall.** Strongest argument: the Free plan delivers only to verified addresses. Rejected: the network is not yet described in this repository.

### Container

- **Unprivileged.** Strongest argument: root in the container maps to an unprivileged user on the host, so an escape gains no host privileges, and the LXC project considers this design safe ([Proxmox wiki](https://pve.proxmox.com/wiki/Unprivileged_LXC_containers)). Chosen.
- **Privileged.** Rejected: the relay needs no host access.

### Security updates

- **`unattended-upgrades`, configured by Ansible.** Strongest argument: by default it installs security updates without new features ([Debian wiki](https://wiki.debian.org/UnattendedUpgrades)), so the guest stays patched after months away. Chosen.
- **Upgrades run by the user with Ansible.** Strongest argument: every change is deliberate and visible. Rejected: months without patches when the user is away.
- **Recreating the container from a new template.** Strongest argument: fits a stateless guest. Rejected: Proxmox templates are released rarely, so upgrades are needed anyway.
- **Automatic reboot after upgrades.** Rejected: the kernel belongs to the Proxmox host, and host reboots for kernel updates restart the container anyway.

The guest type is decided in [ADR 8](0008-ansible-for-guest-configuration.md).

## Decision

- Postfix in an unprivileged LXC container created by OpenTofu and configured by Ansible.
- `mynetworks` lists the IP addresses of the senders only: `pve01` at first, and each service when this repository creates it.
- Postfix relays to `smtp.mx.cloudflare.net:465` with implicit TLS, the only submission mode Cloudflare offers ([docs](https://developers.cloudflare.com/email-service/api/send-emails/smtp/)). The username is `api_token`; the password is a Cloudflare API token with the Email Sending: Edit permission, stored in a `*.sops.yaml` file. The token expires after one year.
- Before configuring, the playbook upgrades all packages unless `unattended-upgrades` succeeded in the last two days (`/var/lib/apt/periodic/upgrade-stamp`), so a rebuilt guest is patched at once and later runs skip the upgrade. `unattended-upgrades` installs updates daily from its default Debian origins, which cover stable point releases as well as security updates (`Origins-Pattern` in `/etc/apt/apt.conf.d/50unattended-upgrades`). On 2026-12-02 its first run installed all pending updates. `needrestart` restarts services that use replaced libraries; in its default interactive mode it only lists those services when run by unattended-upgrades ([needrestart.conf](https://github.com/liske/needrestart/blob/master/ex/needrestart.conf)), so it is set to restart automatically.

## Consequences

- Every new recipient verifies their address through a Cloudflare email before mail reaches them; mail to an unverified address is refused with `550 5.7.1`.
- Email Sending is in beta, and its daily quota is not published.
- Any process inside the container can also relay, through `sendmail` or loopback: `mynetworks` does not apply to local submission ([`authorized_submit_users`](https://www.postfix.org/postconf.5.html#authorized_submit_users)).
- Rebuilding the container loses mail still in the queue.
- Changing provider changes the relay host, port and credential only.
- Tested: a message reached a verified address with SPF, DKIM and DMARC passing; a host outside `mynetworks` got `554 5.7.1 ... Access denied`.
- Tested: a rebuild with `tofu apply -replace=proxmox_virtual_environment_container.smtp` and the playbook gave a working relay. A rebuilt container has new SSH host keys: replace them in `ssh/known_hosts` as ADR 8 describes before running the playbook. A full `tofu destroy` would fail on the template, since deleting a volume needs `Datastore.Allocate` on `assets`, which the token does not have.
- The first test message landed in spam: a new sender and a message without a `To:` header.
- `pve01` may relay, but its notification target is configured with the virtualization host, later in the roadmap.
- The Cloudflare token expires on 2027-12-01 and must be renewed before then.
- `needrestart` never restarts `dbus` and `systemd-logind` by default; they pick up new libraries when the container restarts.
- Backing out: remove the container from `tofu/pve01_containers.tf` and apply, revoke the Cloudflare token, offboard the domain from Email Sending, and delete `ansible/smtp.yml` and its template. No data is lost.
