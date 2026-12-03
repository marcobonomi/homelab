data "proxmox_version" "this" {}

resource "proxmox_download_file" "debian_13" {
  node_name    = local.node
  datastore_id = "assets"
  content_type = "vztmpl"
  url          = "https://download.proxmox.com/images/system/debian-13-standard_13.6-1_amd64.tar.zst"

  # From https://download.proxmox.com/images/aplinfo-pve-9.dat
  checksum           = "4c0c27ca6ceab5ef0b84db57825a00f26157ef1854bafe97297813e1cbe8ecb8cc9c453cab6b3b0efe1ba193a50c47ece1e41d950e411b8730b835b71e9e754b"
  checksum_algorithm = "sha512"
}

# Outbound mail relay (ADR 9), following the guest conventions of ADR 10.
resource "proxmox_virtual_environment_container" "smtp" {
  description = "Outbound mail relay, managed by OpenTofu."

  node_name     = local.node
  vm_id         = 2015
  pool_id       = "tofu"
  unprivileged  = true
  start_on_boot = true

  # Newer distributions need nesting in unprivileged containers (provider docs).
  features {
    nesting = true
  }

  operating_system {
    template_file_id = proxmox_download_file.debian_13.id
    type             = "debian"
  }

  cpu {
    cores = 1
  }

  memory {
    dedicated = 512
  }

  disk {
    datastore_id = "zfs-fast"
    size         = 4
  }

  network_interface {
    name    = "eth0"
    bridge  = "vmbr0"
    vlan_id = 20
  }

  initialization {
    hostname = "smtp"

    dns {
      domain  = "server.internal.marcobonomi.com"
      servers = ["10.20.0.254"]
    }

    ip_config {
      ipv4 {
        address = "10.20.0.15/24"
        gateway = "10.20.0.254"
      }
    }

    user_account {
      keys = local.ssh_keys
    }
  }

  # The provider replaces the container when the keys change; Ansible manages them after creation (ADR 8).
  lifecycle {
    ignore_changes = [initialization[0].user_account]
  }
}
