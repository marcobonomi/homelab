# 1. Development container

Date: 2026-11-29

Status: Accepted

## Context

This repository needs command-line tools such as OpenTofu, Ansible, SOPS, age and gitleaks. If they are installed by hand on whatever workstation is in use, their versions are recorded nowhere. The homelab then cannot be rebuilt from this repository alone, and the six-month test fails.

This decision serves the first purpose of the repository, running the homelab, because it makes the toolchain reproducible on any workstation. It also serves the second purpose, learning, because it is a first hands-on use of containers.

## Options considered

### Dev container

A container defined in `.devcontainer/devcontainer.json`, following the open [Development Container Specification](https://containers.dev/). VS Code opens the repository inside it through the Dev Containers extension.

- Strongest argument: the environment and the tool versions are defined in the repository, and the specification is a widely used standard.
- Chosen.

### Distrobox

A container that integrates with the host and shares the home directory ([distrobox](https://distrobox.it/)).

- Strongest argument: the tools behave as if they were installed on the host, so every terminal can use them without extra steps.
- Rejected: the tool versions are not recorded in this repository.

### Tools installed on the host

The tools are installed on the workstation with its package manager or with Homebrew.

- Strongest argument: it is the simplest option, with no container image to maintain.
- Rejected: the tool versions live on the workstation, not in this repository.

## Decision

The repository uses a dev container, opened from VS Code. The base image is `mcr.microsoft.com/devcontainers/base:debian-13`, pinned by digest so that every build starts from the same image. Each tool is added to the container in the same pull request as the first change that uses it, so that the container never holds unused tools.

The digest is updated by hand until Renovate is adopted. Renovate has a manager for `devcontainer.json` that updates the `image` field ([Renovate docs](https://docs.renovatebot.com/modules/manager/devcontainer/)), and it will be adopted with its own ADR.

## Consequences

- Maintenance: the image digest and the tool versions are updated by hand until Renovate is adopted.
- The tools exist only inside the container. Commands that need them run in a terminal inside the container, not on the host.
- The workstation needs a container engine. With Docker, membership in the `docker` group grants root-equivalent access to the host ([Docker docs](https://docs.docker.com/engine/security/#docker-daemon-attack-surface)).
- Backing out: delete `.devcontainer/` and install the tools on the host.
