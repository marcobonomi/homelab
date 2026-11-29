# 5. Secrets with SOPS and age

Date: 2026-11-29

Status: Accepted

## Context

The README requires secrets and identifiers to be encrypted with SOPS, and the rebuild test needs the repository, the encryption key and the data backups. The repository is public, so every encrypted file can be copied and stays in the history: if the key leaks, every secret ever committed must be rotated, not only re-encrypted ([OWASP, §9.2](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)). Claude Code runs in the same dev container (ADR 2).

No secret exists yet. ADR 1 adds a tool with the first change that uses it; SOPS comes earlier because the key, its backup and its restore must be in place before the first secret, which the backups will bring, and adding SOPS together with the backups would break "one major tool at a time".

This serves the first purpose, running the homelab, and the second, learning SOPS, a widely used tool that is new to the user and a [CNCF Sandbox project](https://www.cncf.io/projects/sops/) since 2023.

## Options considered

### Backend

- **age with a dedicated key.** Strongest argument: "It's recommended to use age over PGP, if possible" ([SOPS docs](https://getsops.io/docs/usage/identities/age/)). Chosen, following that recommendation.
- **age with the existing SSH key.** Strongest argument: no new key. Rejected: secrets would depend on the SSH access key.
- **PGP.** Strongest argument: widely used, with hardware keys through `gpg-agent`. Rejected: more complex, and SOPS recommends age.
- **Cloud KMS.** Strongest argument: the key is never on disk and access is logged. Rejected: a restore would depend on a cloud account and the network.

### Key type

- **Post-quantum hybrid** (`age-keygen -pq`, ML-KEM-768 + X25519), supported since SOPS 3.12.0 ([changelog](https://github.com/getsops/sops/blob/main/CHANGELOG.md)). Strongest argument: the encrypted files are public forever, so they can be stored now and attacked later. Chosen for this reason.
- **X25519.** Strongest argument: a short recipient, compatible with any version. Rejected for the same reason.

### Key location

- **File on the host, bind-mounted read-only.** Strongest argument: one visible file, independent of the container engine, kept across rebuilds. Chosen.
- **Podman secret.** Strongest argument: permissions set at mount time. Rejected: the default `file` driver is not documented as encrypted ([Podman docs](https://docs.podman.io/en/latest/markdown/podman-secret-create.1.html)), and it ties the repository to Podman.
- **Container volume.** Strongest argument: nothing on the host. Rejected: easy to lose with a prune, and not visible.
- **Password manager through `SOPS_AGE_KEY_CMD`.** Strongest argument: the key never touches the disk in plain text. Rejected: it needs a password manager CLI in the container.

### Key protection

- **Passphrase** (`age -p`), without `gpg-agent` caching. Strongest argument: the key is encrypted at rest, and nothing in the container, Claude Code included, can decrypt without the user ([OWASP, §6.3](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)). Chosen, because files committed under a plain key stay tied to it.
- **Plain key file.** Strongest argument: tools can decrypt without a prompt. Rejected: anything in the container could decrypt.
- **Hardware key** (`age-plugin-yubikey`). Strongest argument: the key never leaves the device. Deferred: not verified with SOPS in a container; it would supersede this ADR.

### Key backup

- **One key.** Copies of the encrypted key file and of the passphrase, kept apart. Strongest argument: the smallest option, with a simple restore to test. Chosen.
- **A second recovery recipient.** Strongest argument: survives a lost passphrase or workstation, and is needed with a hardware key. Deferred to the hardware key; `sops updatekeys` adds it later.

### CI

- **CI does not decrypt.** Strongest argument: the key never reaches GitHub, and CI only runs Gitleaks ([OWASP, §3.3](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)). Chosen.
- **A second key as a GitHub secret.** Rejected: a key that decrypts everything, for a use that does not exist.

## Decision

- `.devcontainer/scripts/install-sops.sh` and `install-age.sh` install SOPS 3.13.3 and age 1.3.2 (`age` and `age-keygen` only) in the Dockerfile, checked against pinned SHA-256 values that match the GitHub asset digests.
- `.sops.yaml` has one creation rule: files ending in `.sops.yaml` are encrypted, all values, for one post-quantum age recipient. SOPS refuses any other file.
- The private key is `~/.config/sops/age/keys.txt` on the host, encrypted with a generated passphrase and mounted read-only at the default path in the container.
- `GPG_AGENT_INFO=""` makes SOPS ask for the passphrase on the terminal instead of `gpg-agent`, which would cache it. This relies on `NewConn` in `getsops/gopgagent`, not on documented behaviour.
- Backup: the encrypted key file is copied to the password manager and to a USB drive; the passphrase is in the password manager and on paper, kept apart from the USB drive.

## Consequences

- Tested: decryption works from the user's terminal and fails from Claude Code's shell, which has no `/dev/tty`; SOPS refuses a file outside the rule; the USB copy and the passphrase alone decrypt a test file. The restore test needs `XDG_CONFIG_HOME` pointed at an empty directory, because SOPS loads every key source it finds.
- Every decryption asks for the passphrase. Tools that decrypt without a terminal, such as the OpenTofu SOPS provider or Ansible, may fail; this is checked when they are adopted.
- After a SOPS upgrade, the Claude Code test is repeated, since the `gpg-agent` bypass is undocumented.
- Changing the key: `sops updatekeys`, then `sops rotate --in-place` ([SOPS docs](https://getsops.io/docs/usage/key-management/)). Old ciphertexts stay in the history, so the old key stays protected; if it leaks, the secrets are rotated.
- Gitleaks does not recognise every secret, such as a Wi-Fi passphrase, so a `*.sops.yaml` file committed in plain text could pass. The first encrypted file comes with a pre-commit and CI check that rejects any `*.sops.yaml` file without SOPS metadata.
- The SHA-256 values guarantee the same file, not its origin. The SOPS Sigstore signature and the age Sigsum proofs are not verified.
- Maintenance: versions and SHA-256 values are updated by hand until Renovate is adopted; the restore test is repeated after any change to the backup.
- Backing out: decrypt every `*.sops.yaml` file and move its values elsewhere, then delete `.sops.yaml`, the install scripts, their Dockerfile lines, the mount and `GPG_AGENT_INFO`.
