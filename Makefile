# Shortcuts for OpenTofu and Ansible, run from the repository root (ADR 16).
# Every target decrypts its secrets with sops exec-env, so it asks for the age passphrase (ADR 5).
# Extra arguments go in ARGS, for example: make plan ARGS='-replace=module.smtp.proxmox_virtual_environment_vm.this'

ARGS ?=

.PHONY: init plan apply

init:
	cd tofu && sops exec-env secrets.sops.yaml 'tofu init $(ARGS)'

plan:
	cd tofu && sops exec-env secrets.sops.yaml 'tofu plan -out=tfplan $(ARGS)'

# Applies the plan saved by the last make plan, nothing else, without asking for confirmation.
apply:
	cd tofu && sops exec-env secrets.sops.yaml 'tofu apply $(ARGS) tfplan'

# make check-<playbook>, for example make check-finance: dry run with the changes shown.
check-%:
	cd ansible && sops exec-env secrets.sops.yaml 'ansible-playbook $*.yml --check --diff $(ARGS)'

# make play-<playbook>, for example make play-finance.
play-%:
	cd ansible && sops exec-env secrets.sops.yaml 'ansible-playbook $*.yml $(ARGS)'
