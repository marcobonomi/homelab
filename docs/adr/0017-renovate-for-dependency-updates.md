# 17. Renovate for dependency updates

Date: 2026-12-24

Status: Accepted

## Context

Container images, tool versions with their SHA-256 values, the dev container base image, GitHub Actions and the OpenTofu provider are pinned and updated by hand. ADRs 1, 3, 4, 5, 6 and 8 defer this to Renovate. Finding and preparing container updates is the main cost.

This serves the first purpose, running the homelab.

## Options considered

### Tool

- **Renovate.** Strongest argument: a [Quadlet manager](https://docs.renovatebot.com/modules/manager/quadlet/), and [regex managers](https://docs.renovatebot.com/modules/manager/regex/) for the install scripts; the `github-release-attachments` datasource downloads the new release asset and hashes it, so the SHA-256 moves with the version ([source](https://github.com/renovatebot/renovate/blob/45.51.1/lib/modules/datasource/github-release-attachments/index.ts)). Chosen.
- **Dependabot.** Strongest argument: built into GitHub, with no token to manage. Rejected: Quadlet is not among its [supported ecosystems](https://docs.github.com/en/code-security/dependabot/ecosystems-supported-by-dependabot/supported-ecosystems-and-repositories), and it has no regex or custom file support there, so the container images and the install scripts would stay manual.

### Where Renovate runs

- **Mend Renovate app.** Strongest argument: free for public repositories, nothing to maintain ([Mend](https://docs.renovatebot.com/mend-hosted/overview/)). Rejected: a third-party app with write access to the repository; self-hosted, the token is mine and limited to this repository.
- **Self-hosted in GitHub Actions** with [`renovatebot/github-action`](https://github.com/renovatebot/github-action). Strongest argument: the workflow, the Renovate version and the token are in this repository and under my control. Chosen.

### Token

- **`GITHUB_TOKEN`.** Strongest argument: no secret to manage. Rejected: workflows on its pull requests need manual approval, and the GitHub Actions manager needs the `workflow` scope ([action README](https://github.com/renovatebot/github-action)).
- **Classic PAT.** Rejected: `public_repo` or `repo` covers every repository of the account.
- **GitHub App.** Strongest argument: its own identity and one-hour tokens. Rejected: an app to create and install, and a private key that does not expire.
- **Fine-grained PAT limited to this repository.** Strongest argument: one secret, with access to nothing else. Chosen.

### Applying the updates

- **Apply from CI with a self-hosted runner.** Strongest argument: merging would be deploying. Rejected: GitHub advises against self-hosted runners on public repositories ([secure use](https://docs.github.com/en/actions/reference/security/secure-use)), runner groups restricted to selected workflows exist only for organizations ([docs](https://docs.github.com/en/enterprise-cloud@latest/actions/how-tos/manage-runners/self-hosted-runners/manage-access)), and the runner would need a key without passphrase, against [ADR 5](0005-secrets-with-sops-and-age.md). A pull-based agent such as `ansible-pull` is left to its own ADR.
- **Apply by hand before merging.** Chosen.

## Decision

- [`renovate.json`](../../renovate.json) extends `config:recommended` and adds:
  - regex managers for the install scripts (release tag and SHA-256), the Ansible packages (PyPI) and `required_version` (OpenTofu releases); the `terraform` manager reads `required_version` as `hashicorp/terraform`, so its own entry is disabled;
  - the OpenTofu registry for providers;
  - a "dev container" group for everything under `.devcontainer/` and `required_version`, so that each update needs one rebuild; services stay in separate pull requests, so that a failure points to one update; a group for Immich; no PostgreSQL major update for Immich, since it needs a data migration.
- `immich-server` is pulled from Docker Hub (`docker.io/altran1502/immich-server`), which the Immich release workflow also publishes to ([docker.yml](https://github.com/immich-app/immich/blob/main/.github/workflows/docker.yml)), with the same digest. On ghcr.io it has about 35,000 tags over 36 pages, and ghcr.io answers 429 without `Retry-After` partway through, so the lookup failed there; Docker Hub has 568 tags.
- The install scripts keep the release tag (`tag="v1.13.9"`), because the datasource looks the release up by that exact tag.
- [`.github/workflows/renovate.yaml`](../../.github/workflows/renovate.yaml) runs daily and on demand, never on pull requests. The action is pinned by SHA and the Renovate image by tag and digest; Renovate updates both.
- The token is the repository secret `RENOVATE_TOKEN`: a fine-grained PAT for this repository only, with the repository permissions the [Renovate docs](https://docs.renovatebot.com/modules/platform/github/) list: Commit statuses, Contents, Issues, Pull requests and Workflows read and write, Dependabot alerts read. It expires and is rotated.
- No automerge: `main` reflects reality, so each update is applied before its pull request is merged.
- `rebaseWhen` is `behind-base-branch`: updates are applied from their branch, so a branch behind `main` would undo the updates merged since. The default, `auto`, rebases only conflicted branches here, since there is no automerge and the ruleset does not require up-to-date branches ([`rebaseWhen`](https://docs.renovatebot.com/configuration-options/#rebasewhen)).

## Consequences

- Tested: a local run (`--platform=local --dry-run=lookup`) finds every pinned dependency, the custom managers included, and proposes updates with their new digest or SHA-256, `immich-server` included.
- After each merge, the workflow is run again, so that the other branches are rebased before the next one is applied.
- Each pull request is applied before merging: `make check-<playbook>` and `make play-<playbook>` for images, `make plan` and `make apply` for the provider, a dev container rebuild for tools.
- At each Immich release, changes to its `docker-compose.yml` are still ported by hand ([ADR 12](0012-podman-with-quadlet.md)).
- Not covered: the Proxmox template URL in `tofu/pve01_containers.tf` and the unpinned dependencies of the Ansible packages.
- Provider updates: Renovate writes `.terraform.lock.hcl` without the hash of the release `manifest.json`, which `make init` adds; that line is committed to the pull request before merging (first seen with `0.127.0`).
- Dev container feature updates: the `devcontainer` manager does not update `devcontainer-lock.json` ([discussion](https://github.com/renovatebot/renovate/discussions/43169)); the rebuild rewrites it, and the new file is committed to the pull request before merging (first missed with `node` v2).
- Pull requests and commits appear under my account. Pull requests that change `.github/workflows/renovate.yaml` change code that holds the token, so they are reviewed line by line.
- When the token expires, the workflow fails until a new one is stored.
- Backing out: delete the workflow, `renovate.json`, the secret and the token; the `# renovate:` comments in the install scripts are harmless.
