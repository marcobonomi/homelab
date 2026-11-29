# 4. Dockerfile for the development container

Date: 2026-11-29

Status: Accepted

## Context

ADR 1 builds the dev container from a base image and features. ADR 3 added the first tool that is not a feature, Gitleaks, installed by `postCreateCommand`. SOPS and age come next, then OpenTofu and Ansible, so the `postCreateCommand` chain would grow with each tool, and every tool would be downloaded again each time the container is created.

This serves the first purpose, running the homelab, and the second, learning to build container images.

## Options considered

- **Base image, features and `postCreateCommand`**, as in ADR 1 and ADR 3. Strongest argument: no Dockerfile, the fewest files. Rejected: tools are reinstalled at every container creation, and one JSON string lists every installer.
- **Local Features**, one `.devcontainer/features/<tool>/` folder per tool ([spec](https://containers.dev/implementors/features/)). Strongest argument: the mechanism the spec provides, already used for node, gh and Claude Code, and the base image stays in `devcontainer.json`. Rejected: two files per tool, including a Feature `version` to maintain apart from the tool version, in a format less widely known than a Dockerfile.
- **Dockerfile that installs the tools**, with install scripts in `.devcontainer/scripts/`, following the layout of [devcontainers/ci](https://github.com/devcontainers/ci/tree/main/.devcontainer). Strongest argument: a widely known standard, with tools in cached image layers and `postCreateCommand` left to configure the workspace. Chosen, because the user wants a setup as close to the standard as possible and the easiest to maintain over time.

## Decision

- `devcontainer.json` builds from `.devcontainer/Dockerfile` ([`build.dockerfile`](https://containers.dev/implementors/json_reference/)).
- A tool with a maintained Feature is added as a Feature, pinned by `devcontainer-lock.json`; any other tool gets an install script in the Dockerfile. Strongest argument for moving the Features into the Dockerfile as well: one file, and an image buildable without the Dev Container CLI. Rejected: it means writing and maintaining install scripts that upstream already maintains.
- The Dockerfile starts from the base image of ADR 1, pinned by digest, and runs one install script per tool from `.devcontainer/scripts/`.
- `postCreateCommand` only sets `core.hooksPath`.

## Consequences

- The scripts keep `sudo`, so the same script runs in the Dockerfile and on the CI runner. CI runs the script directly and does not build the image.
- The base image digest moves from `devcontainer.json` to the Dockerfile; Renovate, once adopted, must cover both files.
- Maintenance: one more file to read. A change to a script rebuilds its layer and the ones after it.
- Backing out: put `image` back in `devcontainer.json` and run the scripts from `postCreateCommand`.
