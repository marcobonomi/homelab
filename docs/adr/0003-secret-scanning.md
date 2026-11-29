# 3. Secret scanning

Date: 2026-11-29

Status: Accepted

## Context

The repository is public, and both the user and Claude Code commit to it. OWASP recommends detecting secrets before commit, "in the IDE, as part of test-driven development, or via pre-commit hook" ([OWASP, §8.1](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html)). An IDE check does not cover files written by Claude Code, and there is no test suite, so a hook is used. A hook can be skipped with `--no-verify`, so CI checks again.

This serves the first purpose, running the homelab, and the second, learning Git hooks and GitHub Actions.

## Options considered

### Scanner

- **Gitleaks.** Strongest argument: the most widely used option, and stable ("feature complete", security patches only). Chosen for these reasons.
- **Betterleaks**, the successor by the Gitleaks authors. Strongest argument: actively developed. Rejected: v2 is still a release candidate, with a migration from v1.
- **TruffleHog.** Strongest argument: verifies findings against the provider. Rejected: verification sends the secret over the network.
- **detect-secrets.** Strongest argument: a baseline for existing findings. Rejected: there are none, and the last release is from 2024.

### Local hook

- **pre-commit framework.** Strongest argument: more hooks can be added with a few lines of configuration. Rejected: the user prefers more control and less third-party code.
- **Hand-written hook** in `.githooks/`. Strongest argument: two short files, and a binary pinned by SHA-256. Chosen.

### CI

- **gitleaks-action.** Strongest argument: maintained upstream, with inline PR comments. Rejected for the same reason as pre-commit. Its source also shows that it scans only the commits of the event and needs `pull-requests: write`.
- **Direct workflow step.** Strongest argument: a read-only token, a full-history scan, and the same install script as the dev container. Chosen.

## Decision

- `.devcontainer/scripts/install-gitleaks.sh` installs Gitleaks 8.30.1, checked against a pinned SHA-256, in the dev container and in CI.
- `.githooks/pre-commit` runs Gitleaks on staged changes. `postCreateCommand` enables it with `core.hooksPath`.
- `.github/workflows/gitleaks.yaml` scans the whole history. The `Protect main` ruleset requires its `gitleaks` check.
- GitHub secret scanning and repository push protection are enabled as a further layer.

## Consequences

- A secret found by CI is already public in the pull request diff and must be rotated. A revert does not clear the finding; the branch must be rewritten. See [docs/notes/gitleaks-scan-modes.md](../notes/gitleaks-scan-modes.md).
- Commits made outside the container fail with `gitleaks: not found`, because `core.hooksPath` lives in the shared `.git/config`.
- Only `linux_x64` is supported. The release has no signatures, so the SHA-256 guarantees the same file, not its origin.
- A broken workflow blocks every merge. The way back is to edit the ruleset as admin.
- Maintenance: the Gitleaks version and SHA-256 and the `actions/checkout` SHA are updated by hand until Renovate is adopted. Betterleaks is re-evaluated once v2 is stable.
- Backing out: delete the script, `.githooks/`, the workflow and `postCreateCommand`, run `git config --unset core.hooksPath`, and remove the required check.
