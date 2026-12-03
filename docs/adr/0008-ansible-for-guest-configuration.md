# 8. Ansible for guest configuration

Date: 2026-12-01

Status: Accepted

## Context

The first guest created with OpenTofu is an outbound mail relay ([ADR 9](0009-outbound-mail-relay.md)). Its configuration must come from this repository, so that the guest can be rebuilt without losing anything. OpenTofu creates the guest but does not configure the software inside it.

The roadmap placed Ansible after backups, for the virtualization host only, and the README asks for one major tool at a time.

This serves the first purpose, running the homelab. The user already knows Ansible.

## Options considered

### How configuration reaches a guest

- **Ansible over SSH into the guest.** Strongest argument: it changes configuration in place, so the same approach works for stateful guests that cannot be recreated at every change. Chosen, because recreating guests from cloud-init snippets is not manageable once stateful guests exist.
- **cloud-init user data from snippets.** Strongest argument: one tool only, and recreating a stateless guest at every change is the intended model. Rejected: cloud-init runs at first boot only, so every change recreates the guest, which does not work for stateful guests; snippet uploads also need SSH to the Proxmox node ([provider docs](https://github.com/bpg/terraform-provider-proxmox/blob/main/docs/index.md)).
- **Manual configuration.** Strongest argument: the fastest start. Rejected: the configuration would not be in the repository.

### Guest type for configuration by Ansible

- **LXC container.** Strongest argument: less memory and disk than a virtual machine, and no cloud image to import. Chosen.
- **Virtual machine.** Strongest argument: its own kernel. Rejected: the isolation of a separate kernel is not needed for an internal relay (assumption, not verified).

### Installation in the dev container

- **`ansible-core` from PyPI in a virtual environment, with the main packages pinned by version.** Strongest argument: a known version at each rebuild, and 2.22 is supported until May 2028 ([support matrix](https://docs.ansible.com/projects/ansible/devel/reference_appendices/release_and_maintenance.html)). Chosen.
- **The same, with every dependency pinned by version and hash.** Strongest argument: the same model as OpenTofu in ADR 6, so no dependency changes between rebuilds. Rejected: hashes for every dependency cost more to maintain than they protect a development container.
- **Debian trixie package.** Strongest argument: one line in the Dockerfile, signed by apt, with no Python dependencies to pin. Rejected: it ships `2.19.11-0+deb13u1` ([sources.debian.org](https://sources.debian.org/src/ansible-core/)), and 2.19 reaches its upstream end of life in November 2026; the version is not pinned and changes at each rebuild.

### Trusted guest host keys

The dev container loses `~/.ssh/known_hosts` at every rebuild.

- **`ssh/known_hosts` in this repository.** Strongest argument: trust in each guest is rebuilt with the repository on any machine, and a changed host key shows up as a diff in a pull request. Chosen.
- **A volume for `~/.ssh`, as for the GitHub CLI login in ADR 7.** Strongest argument: one line, and no commit after a guest is rebuilt. Rejected: trust stays outside the repository, and a new machine needs a manual check from the Proxmox console.
- **Fixed host keys, with the private keys encrypted with SOPS and installed by Ansible.** Strongest argument: a rebuilt guest keeps its identity. Rejected: more private keys to manage than a stateless guest justifies.

## Decision

- OpenTofu creates guests, with a user and an SSH key set through the API, which needs no SSH to the node.
- Ansible configures the software inside guests.
- Ansible enters the roadmap now, before backups. OpenTofu and Ansible land in the same pull request, so that `main` gets a working relay instead of an empty container.
- `ansible-core` `2.22.0` and `ansible-lint` `26.11.0`, installed by `.devcontainer/scripts/install-ansible.sh` with `pip install` in a virtual environment (`python3-venv` from Debian). Their versions follow the two-week rule of ADR 6; their dependencies are not pinned.
- Ansible uses the user's existing SSH key, from the ssh-agent that VS Code forwards into the dev container. A dedicated key on the same machine and in the same agent would add no isolation. If the key is rotated, its public key is updated here too.
- OpenTofu sets the user's public key for `root` at creation, the only time the provider applies it ([provider docs](https://github.com/bpg/terraform-provider-proxmox/blob/main/docs/resources/virtual_environment_container.md)). From then on, Ansible manages `authorized_keys` from a list of public keys in this repository, so a key can be added or removed without recreating the container. The provider replaces the container when its keys change, so OpenTofu ignores later changes to them; a rebuilt container gets the current list.
- Each identity gets its own key: a future CI pipeline gets a separate key, revocable alone.
- Ansible trusts only the host keys in `ssh/known_hosts` (`ssh_common_args` in `ansible/ansible.cfg`, which keeps Ansible's default `ssh_args`). A new or rebuilt guest's keys are added after checking their fingerprint from the Proxmox console with `pct exec <vmid> -- ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`.

## Consequences

- Two new tools are learned at the same time, against "one major tool at a time".
- Tested: the playbook configured the relay, and a second run reported `changed=0`.
- Each rebuild of the dev container installs the latest compatible dependencies, which may be newer than two weeks.
- Maintenance: the two versions in the install script are updated by hand, until Renovate is adopted.
- Backing out: delete `ansible/`, the install script and its Dockerfile lines. Guests keep running with their last configuration.
