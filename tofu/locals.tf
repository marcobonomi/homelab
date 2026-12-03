locals {
  node = "pve01"

  # Public keys allowed to log in as root at creation; Ansible manages them afterwards (ADR 8).
  ssh_keys = compact(split("\n", file("${path.module}/../ssh/authorized_keys")))
}
