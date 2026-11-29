# 2. Claude Code in the dev container

Date: 2026-11-29

Status: Accepted

## Context

Claude Code works on this repository. When it runs on the workstation, the commands it runs have every permission of the workstation user, and it cannot use the tools that exist only in the dev container ([ADR 1](0001-development-container.md)).

This decision serves the first purpose of the repository, running the homelab, because it limits what an assistant can reach. It also serves the second purpose, learning, because it is a first use of an AI assistant inside an isolated environment.

## Options considered

### Claude Code on the workstation

- Strongest argument: no extra configuration. The login, the SSH keys and the GitHub CLI login that already exist on the workstation work as they are.
- Rejected: commands run with the permissions of the workstation user, and the tools of the dev container are out of reach.

### Claude Code in the dev container

Claude Code is installed in the dev container with its official feature ([Claude Code docs](https://code.claude.com/docs/en/devcontainer)).

- Strongest argument: the commands Claude Code runs stay in the container, and they use the same tools as the user.
- Chosen.

## Decision

Claude Code and the GitHub CLI run in the dev container. The secondary choices are these:

- **Version.** Claude Code is installed with the feature `ghcr.io/anthropics/devcontainer-features/claude-code:1.0`, which installs the latest release and updates it automatically. The version is not pinned: unlike OpenTofu, the version of Claude Code does not change what reaches the homelab, and pinning it would mean frequent manual updates.
- **Node.js.** The feature `ghcr.io/devcontainers/features/node:1` is added, because the Claude Code feature failed on this base image with `Failed to install Node.js and npm`. The Claude Code documentation gives this fix.
- **Lock file.** `.devcontainer/devcontainer-lock.json` pins each feature to a digest, so every build runs the same install scripts. It does not pin the versions of the tools those scripts install.
- **Claude Code login.** It is kept in a named volume mounted at `~/.claude`, with `CLAUDE_CONFIG_DIR` pointing to it, so that it survives a rebuild of the container.
- **GitHub CLI login.** It is repeated by hand after each rebuild. Rebuilds are rare, and this avoids another volume.
- **Push.** Git uses the SSH agent that VS Code forwards from the workstation. The SSH keys are not mounted into the container, as the Claude Code documentation recommends.
- **Outbound firewall.** None. The Claude Code documentation says it is not required, and it would need extra container capabilities (`NET_ADMIN`, `NET_RAW`).
- **Bash sandbox.** None. The [sandbox](https://code.claude.com/docs/en/sandboxing) of Claude Code would restrict the files and network destinations that shell commands can reach, which the container does not. It is not used because the dev container already isolates Claude Code from the workstation. The Claude Code documentation also says that in an unprivileged container the sandbox starts only with `enableWeakerNestedSandbox`, which "considerably weakens security".

## Consequences

- Claude Code can still read and change every file in the repository, because the repository is mounted from the workstation. It can also read anything else mounted into the container, including secrets mounted there in the future.
- The Claude Code documentation warns that a container does not prevent a malicious project from exfiltrating what is accessible inside it, including the Claude Code credentials. This repository is the user's own, so the risk is accepted.
- Without a firewall, the container can reach any network destination.
- Maintenance: none for Claude Code, which updates itself. The GitHub CLI login is repeated after each rebuild.
- Backing out: remove the three features, the volume mount and `CLAUDE_CONFIG_DIR` from `.devcontainer/devcontainer.json`, and run Claude Code on the workstation again.
