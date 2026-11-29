# 1. Development container

Date: 2026-11-29

Status: Accepted. Amended by ADR 4: the image is built from a Dockerfile.

## Context

The repository needs tools such as OpenTofu, Ansible, SOPS, age and gitleaks. Installed by hand on a workstation, their versions are recorded nowhere, and the six-month test fails.

This serves the first purpose, running the homelab, through a reproducible toolchain, and the second, learning containers.

## Options considered

- **Dev container**, following the [Development Container Specification](https://containers.dev/) and opened from VS Code. Strongest argument: the environment and tool versions live in the repository, under a widely used standard. Chosen.
- **[Distrobox](https://distrobox.it/).** Strongest argument: the tools behave as if installed on the host. Rejected: tool versions are not recorded in the repository.
- **Tools on the host.** Strongest argument: simplest, with no image to maintain. Rejected: tool versions live on the workstation.

## Decision

- The base image is `mcr.microsoft.com/devcontainers/base:debian-13`, pinned by digest.
- Each tool is added in the pull request of the first change that uses it, so the container holds no unused tools.
- The digest is updated by hand until Renovate, which has a [`devcontainer.json` manager](https://docs.renovatebot.com/modules/manager/devcontainer/), is adopted with its own ADR.

## Consequences

- Maintenance: the image digest and tool versions are updated by hand until Renovate is adopted.
- The tools exist only inside the container.
- The workstation needs a container engine. With Docker, the `docker` group grants root-equivalent access to the host ([Docker docs](https://docs.docker.com/engine/security/#docker-daemon-attack-surface)).
- Backing out: delete `.devcontainer/` and install the tools on the host.
