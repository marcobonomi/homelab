# 19. Host mail through the relay

Date: 2026-12-12

Status: Accepted

## Context

No notification from `pve01` had ever been delivered. Its Postfix had no relay host and delivered straight to the recipient's server, which refused it: `550-5.7.1 The IP you're using to send mail is not authorized`. Proxmox Backup Server had no relay host either. A backup that fails without warning is a data risk, so this is done before the virtualization host milestone that [ADR 9](0009-outbound-mail-relay.md) left it to.

Two more obstacles appeared on the way:

- The router's zone-based firewall dropped traffic from the management VLAN to the server VLAN, so `pve01` could not reach the relay.
- Cloudflare refused the sender `root@pve01.mgmt.internal.marcobonomi.com`: `550 5.7.1 Email sending is not enabled for domain`. It accepts only senders on a domain onboarded for Email Sending ([docs](https://developers.cloudflare.com/email-service/api/send-emails/smtp/)).

This serves the first purpose, running the homelab.

## Options considered

### Path from `pve01` to the relay

- **`relayhost` in the Postfix of `pve01`.** Strongest argument: Postfix queues and retries, and the default `mail-to-root` target stays unchanged. Chosen.
- **A Proxmox SMTP target pointing at the relay.** Strongest argument: native to Proxmox VE, with an explicit sender address. Rejected: "SMTP targets do not have any queuing/retry mechanism" ([docs](https://pve.proxmox.com/pve-docs/chapter-notifications.html)).

### Who applies it

- **By hand now, with Ansible at the virtualization host milestone.** Strongest argument: one line, and Ansible root access to the host is a decision for that milestone. Chosen.
- **OpenTofu.** Strongest argument: one tool for everything on `pve01`. Rejected: the provider manages API objects, not files on the host, and provisioners are "a Last Resort" ([docs](https://opentofu.org/docs/language/resources/provisioners/syntax/)).

### Firewall rule

- **The sender addresses only**, through an IP group on the router. Strongest argument: it matches `relay_senders`, as ADR 9 chose for `mynetworks`. Chosen.
- **The whole management VLAN.** Strongest argument: no router change for a new sender. Rejected: the relay refuses senders outside `relay_senders` anyway, so it would only expose the relay to more devices.

### Sender address

Postfix `smtp_generic_maps` on the relay replaces envelope and header addresses of outgoing mail ([docs](https://www.postfix.org/ADDRESS_REWRITING_README.html#generic)), so the rule lives in this repository.

- **One address per host**, for example `pve01@marcobonomi.com`. Strongest argument: the sender shows which host wrote. Chosen.
- **One address for all hosts.** Strongest argument: a single mail filter catches everything.

## Decision

- On `pve01`, by hand: `postconf -e 'relayhost = [10.20.0.15]:25'`.
- On Proxmox Backup Server, by hand: `postconf -e 'myhostname = pbs.mgmt.internal.marcobonomi.com' 'relayhost = [10.20.0.15]:25'`. Its Postfix used `pbs.local`, which the generic map does not match; only the Postfix name changes, not the system host name, which its TLS certificate pinned on `pve01` may depend on.
- On the router, now in `tofu/unifi_firewall_policies.tf`: policy `ALLOW MGMT → SERVER | SMTP relay`, from the IP group `SMTP relay senders` to `10.20.0.15`, TCP 25, IPv4, with return traffic allowed. The group holds `10.40.0.10` (`pve01`) and `10.40.0.30` (Proxmox Backup Server).
- On the relay, through `ansible/smtp.yml`: a regexp generic map turns `<user>@<host>.<zone>.internal.marcobonomi.com` into `<host>@marcobonomi.com`.

## Consequences

- Tested on 2026-12-12: a mail to `root` on `pve01` arrived from `pve01@marcobonomi.com`, with SPF, DKIM and DMARC passing; one from Proxmox Backup Server arrived from `pbs@marcobonomi.com`.
- The router group and `relay_senders` must hold the same addresses. Both are in this repository, but nothing checks one against the other.
- The Postfix settings on `pve01` and Proxmox Backup Server are not in code until the virtualization host milestone.
- Backing out: `postconf -e 'relayhost ='` on `pve01`, the previous `myhostname` and an empty `relayhost` on Proxmox Backup Server, delete the router policy and group, and revert the generic map in `ansible/smtp.yml`.
