# 7. GitHub CLI login in a volume

Date: 2026-12-01

Status: Accepted

## Context

[ADR 2](0002-claude-code-in-dev-container.md) repeats the GitHub CLI login after each rebuild, to avoid another volume. In practice the repeated login is inconvenient. `gh` stores its token in plain text in `~/.config/gh/hosts.yml` when no credential store is found, which is the case in the dev container. `git push` uses SSH and is not affected.

This serves the first purpose, running the homelab.

## Options considered

### Where the login lives

- **Named volume at `~/.config/gh`.** Strongest argument: the same pattern as the Claude Code volume in ADR 2, with nothing on the host. Chosen.
- **Bind mount of the host's `~/.config/gh`.** Strongest argument: one login shared by the host and the container. Rejected: the container would see the host's token, and a host that keeps the token in its keyring has none in that file.
- **Login after each rebuild** (ADR 2). Strongest argument: the token lives only as long as the container, which also runs Claude Code. Rejected: a login at every rebuild.

### Token

- **Default browser login with `--expiring`.** Strongest argument: no extra steps, and `gh` refreshes a short-lived token automatically. Chosen.
- **Fine-grained personal access token limited to this repository.** Strongest argument: access to this repository only. Rejected: too inconvenient, with manual renewal, and `gh auth login --help` discourages passing fine-grained tokens to `--with-token`.
- **Fine-grained token in `GH_TOKEN`**, which `gh` recommends for fine-grained tokens. Rejected: from a SOPS file, every `gh` command would ask for the age passphrase and Claude Code could not read CI results; from the host environment, the token would be in plain text in the shell configuration.

## Decision

- `.devcontainer/devcontainer.json` mounts the volume `gh-config-${devcontainerId}` at `/home/vscode/.config/gh`.
- `.devcontainer/scripts/post-create.sh` gives the mount point to `vscode`, since a new volume may be owned by `root`.
- The login is `gh auth login --web --clipboard --expiring`.

## Consequences

- Tested: the login survives a rebuild. On 2026-12-01, github.com issued an access token valid for 8 hours and a refresh token valid for 6 months.
- The token has the `gist`, `read:org` and `repo` scopes, on every repository of the account, and it stays in plain text in the Podman volume between rebuilds. Anything in the container, Claude Code included, can use it.
- After the refresh token expires, or after a volume prune, the login is repeated.
- Backing out: remove the mount and the `chown` line, remove the volume with `podman volume rm`, and revoke the GitHub CLI in the account's authorized OAuth apps.
