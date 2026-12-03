# 11. Claude Code updates

Date: 2026-12-03

Status: Accepted

## Context

[ADR 2](0002-claude-code-in-dev-container.md) lets Claude Code update itself. In the dev container the update fails: the Claude Code feature installs it with `npm install -g` as `root`, and `vscode` cannot write to the package directory.

This serves the first purpose, running the homelab.

## Options considered

- **`DISABLE_UPDATES=1` in the container environment, with a rebuild as the only way to update.** Strongest argument: one documented variable ([environment variables](https://code.claude.com/docs/en/env-vars)), and the version changes only at a rebuild, which installs the latest one. Chosen.
- **`DISABLE_AUTOUPDATER=1`.** Strongest argument: a manual `claude update` stays available. Rejected: it fails for the same permission reason.
- **Make the package directory writable by `vscode` in `post-create.sh`.** Strongest argument: Claude Code stays current between rebuilds, security fixes included. Rejected: it depends on the path where the Node.js feature installs packages, which includes the Node.js version, and the rebuild already installs the latest version.
- **The variable in `.claude/settings.json`.** Strongest argument: the Claude Code documentation sets it there ([setup](https://code.claude.com/docs/en/setup)). Rejected: the failure comes from how the container installs Claude Code, and the project settings also apply outside the container.

## Decision

- `.devcontainer/devcontainer.json` sets `DISABLE_UPDATES=1` in `containerEnv`.
- Claude Code is updated by rebuilding the dev container.

## Consequences

- Tested: after a rebuild, `claude update` answers "Updates are disabled by your administrator".
- Claude Code keeps its version between rebuilds. After months away, rebuild the dev container before working.
- Backing out: remove the variable from `.devcontainer/devcontainer.json`.
