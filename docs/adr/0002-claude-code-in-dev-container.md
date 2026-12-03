# 2. Claude Code in the dev container

Date: 2026-11-29

Status: Accepted; the GitHub CLI login is amended by [ADR 7](0007-github-cli-login-in-a-volume.md), and updates by [ADR 11](0011-claude-code-updates.md)

## Context

On the workstation, the commands Claude Code runs have every permission of the workstation user, and the tools of the dev container ([ADR 1](0001-development-container.md)) are out of reach.

This serves the first purpose, running the homelab, by limiting what an assistant can reach, and the second, learning to run an AI assistant in an isolated environment.

## Options considered

- **Claude Code on the workstation.** Strongest argument: no extra configuration; existing logins and SSH keys work as they are. Rejected: workstation permissions, and no access to the container tools.
- **Claude Code in the dev container**, with its [official feature](https://code.claude.com/docs/en/devcontainer). Strongest argument: commands stay in the container and use the same tools as the user. Chosen.

## Decision

- Claude Code is installed with `ghcr.io/anthropics/devcontainer-features/claude-code:1.0` and updates itself. Its version is not pinned, because it does not change what reaches the homelab.
- `ghcr.io/devcontainers/features/node:1` is added, because the Claude Code feature failed on this image with `Failed to install Node.js and npm`.
- `.devcontainer/devcontainer-lock.json` pins each feature to a digest, not the tools the features install.
- The Claude Code login lives in a named volume at `~/.claude` (`CLAUDE_CONFIG_DIR`), so it survives a rebuild. The GitHub CLI login is repeated after each rebuild, to avoid another volume.
- Git pushes through the SSH agent forwarded by VS Code. SSH keys are not mounted into the container.
- No outbound firewall: the documentation says it is not required, and it needs `NET_ADMIN` and `NET_RAW`.
- No Bash [sandbox](https://code.claude.com/docs/en/sandboxing): the container already isolates Claude Code, and in an unprivileged container the sandbox starts only with `enableWeakerNestedSandbox`, which "considerably weakens security".

## Consequences

- Claude Code can read and change the whole repository and anything else mounted into the container, including future secrets.
- A container does not prevent a malicious project from exfiltrating what is inside it, including the Claude Code credentials. The risk is accepted because the repository is the user's own.
- Without a firewall, the container can reach any network destination.
- Maintenance: the GitHub CLI login after each rebuild.
- Backing out: remove the three features, the volume mount and `CLAUDE_CONFIG_DIR` from `.devcontainer/devcontainer.json`, and run Claude Code on the workstation.
