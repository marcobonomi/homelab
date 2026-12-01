# 6. OpenTofu for Proxmox VE

Date: 2026-12-01

Status: Accepted

## Context

The roadmap describes virtual machines and containers as code. The host runs Proxmox VE 9.2. Existing guests are backed up and stay outside the code; new resources are created as on a freshly installed host.

This serves the first purpose, running the homelab, and the second, learning OpenTofu, which is new to the user.

## Options considered

### Tool

- **OpenTofu.** Strongest argument: open source under [MPL-2.0](https://github.com/opentofu/opentofu/blob/main/LICENSE), with native [state encryption](https://opentofu.org/docs/language/state/encryption/). Chosen because it is open source.
- **Terraform.** Strongest argument: more documentation and examples. Rejected: it is under the [Business Source License](https://github.com/hashicorp/terraform/blob/main/LICENSE).

### Proxmox provider

- **[`bpg/proxmox`](https://github.com/bpg/terraform-provider-proxmox).** Strongest argument: regular stable releases, and it "targets Proxmox VE 9.x and is acceptance-tested against the current 9.x release" ([README](https://github.com/bpg/terraform-provider-proxmox#compatibility)). Chosen.
- **[`Telmate/proxmox`](https://github.com/Telmate/terraform-provider-proxmox).** Strongest argument: more GitHub stars. Rejected: on 2026-12-01 its latest release was `v3.0.2-rc10`, a release candidate.

### State location

- **In the repository, encrypted.** Strongest argument: the state gets an off-host, versioned copy with no extra backup, under the same model as ADR 5. Chosen.
- **Outside the repository.** Strongest argument: no ciphertext is published, and a rebuild on new hardware starts from an empty state; a lost state costs `tofu import` work, not data. Rejected: the state would be one more file to back up, and no backup exists yet.

### Proxmox credentials

- **API token of a dedicated user.** Strongest argument: its own privileges, an optional expiry, and it "can be revoked without disabling the user itself" ([Proxmox docs](https://pve.proxmox.com/wiki/User_Management)); the provider recommends it for production. Chosen.
- **Username and password.** Strongest argument: some operations, such as container bind mounts and unmapped PCI passthrough, require `root@pam` and are not supported via API token ([provider docs](https://github.com/bpg/terraform-provider-proxmox/blob/main/docs/index.md)). Rejected: none of these operations is needed yet.

## Decision

- OpenTofu `v1.13.9`, installed by `.devcontainer/scripts/install-tofu.sh` in the Dockerfile and checked against a pinned SHA-256, like SOPS and age.
- A release is adopted only after it has been public for two weeks, to limit exposure to a compromised or regressed release. Security advisories are read first, to decide whether one justifies an exception.
- Provider `bpg/proxmox` `0.122.0`, with its hashes in `tofu/.terraform.lock.hcl`.
- State is committed, encrypted with `pbkdf2` and `aes_gcm`, with `enforced = true` so that unencrypted state is never written. The passphrase is generated and stored in a `*.sops.yaml` file.
- OpenTofu authenticates with the privilege-separated API token `tofu@pve!homelab`. The user and the token start with the built-in `PVEAuditor` role on `/`, and privileges are added only when a resource needs them. The token is stored in a `*.sops.yaml` file.
- `sops exec-env` passes the token and the passphrase to OpenTofu as environment variables, so every run asks for the age passphrase (ADR 5).

## Consequences

- Tested: `tofu init`, `plan` and `apply` through `sops exec-env` from the user's terminal, with TLS verified; the committed state contains no plain-text values.
- `scripts/check-encrypted.sh` rejects a `*.tfstate` file without the `encryption_version` key, in pre-commit and CI.
- Snippet uploads, such as custom cloud-init user data, need SSH to the node in addition to the token. SSH access is decided when the first such resource is needed.
- If the passphrase leaks, every state in the history is readable, so the secrets it contains are rotated.
- Maintenance: OpenTofu and provider versions are updated by hand until Renovate is adopted.
- Backing out: remove the resources from the state with `tofu state rm`, which leaves the guests running, then delete the OpenTofu code, the state, the install script and its Dockerfile line.
