# 16. Command shortcuts with Make

Date: 2026-12-24

Status: Accepted

## Context

OpenTofu runs in `tofu/` and Ansible in `ansible/`, each through `sops exec-env` on its own secrets file ([ADR 6](0006-opentofu-for-proxmox.md), [ADR 8](0008-ansible-for-guest-configuration.md)). Ansible reads `ansible.cfg` from the current directory, which points to `../ssh/known_hosts`. In practice this means three terminals open, one per directory, and long commands copied each time.

This serves the first purpose, running the homelab.

## Options considered

- **A `Makefile` at the repository root.** Strongest argument: GNU Make is already in the dev container image, so no new tool is installed or pinned, and each recipe shows the full command it runs. Chosen.
- **just or Task.** Strongest argument: a clearer syntax for passing arguments than Make. Rejected: a new tool to install, pin and update.
- **No change.** Strongest argument: the commands stay visible and are learned by typing them. Rejected: the cost of three terminals and copied commands at every run.

## Decision

- `Makefile` targets: `init`, `plan` (saves `tofu/tfplan`), `apply` (applies only that saved plan), `check-<playbook>` (`--check --diff`) and `play-<playbook>`. `ARGS` passes extra arguments.
- Every target runs through `sops exec-env`, as before.
- `make` is installed explicitly in the Dockerfile, so the image does not depend on the base image shipping it.
- `tofu/tfplan` is ignored by Git; it is encrypted like the state ([`versions.tf`](../../tofu/versions.tf)).

## Consequences

- Tested from the repository root: `make check-smtp` and `make plan` decrypted their secrets and ran; `tofu/tfplan` was saved and `git status` does not show it.
- Every target still asks for the age passphrase ([ADR 5](0005-secrets-with-sops-and-age.md)).
- `ARGS` is placed inside single quotes, so it cannot contain a single quote.
- `apply` applies exactly the plan that was reviewed, without asking for confirmation: the saved plan counts as the approval ([`tofu apply`](https://opentofu.org/docs/cli/commands/apply/)). Review the output of `make plan` before running it.
- Backing out: delete the `Makefile`, the `make` package in the Dockerfile and the `tofu/tfplan` line in `.gitignore`, and restore the run commands at the top of the playbooks.
