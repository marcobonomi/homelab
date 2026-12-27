# A guest of the server VLAN (ADR 21): a Fedora virtual machine, its DHCP reservation and its DNS name.

locals {
  domain = "server.internal.marcobonomi.com"
  # BC:24:11 is the prefix that Proxmox VE uses for its guests.
  mac = upper(join(":", concat(["bc", "24", "11"], regexall("..", random_bytes.mac.hex))))
}

# The MAC address is generated here, so that the reservation exists before the first boot.
# random_bytes is sensitive: the address stays out of the plan output.
resource "random_bytes" "mac" {
  length = 3
}

resource "unifi_client" "this" {
  # Lower case, as UniFi returns it: the provider fails updates when only the case differs.
  mac              = lower(local.mac)
  name             = var.name
  fixed_ip         = "10.20.0.${var.host_number}"
  local_dns_record = "${var.name}.${local.domain}"
}

resource "proxmox_virtual_environment_vm" "this" {
  name        = var.name
  description = var.description

  node_name     = var.node
  vm_id         = 2000 + var.host_number
  pool_id       = "tofu"
  on_boot       = true
  protection    = length(var.data_disks) > 0
  scsi_hardware = "virtio-scsi-single"
  # A PCI Express device needs the q35 machine type.
  machine = var.gpu_mapping == null ? null : "q35"

  # Ansible starts the agent after creation, so the provider must not wait for it.
  agent {
    enabled = true

    wait_for_ip {
      disabled = true
    }
  }

  operating_system {
    type = "l26"
  }

  cpu {
    cores = var.cores
    type  = "host"
  }

  memory {
    dedicated = var.memory
  }

  # Shows the boot messages, with the SSH host key fingerprints of the first boot.
  serial_device {}

  # System disk. The provider ignores a new image on an existing disk.
  disk {
    interface    = "scsi0"
    datastore_id = "zfs-fast"
    import_from  = var.image_id
    size         = var.system_disk_size
    discard      = "on"
    ssd          = true
  }

  # Mounted by the Ansible role data_disk.
  dynamic "disk" {
    for_each = var.data_disks

    content {
      interface    = "scsi${disk.key + 1}"
      datastore_id = disk.value.datastore
      size         = disk.value.size
      discard      = "on"
      ssd          = disk.value.ssd
    }
  }

  # Proxmox VE assigns a free device of the mapping at each start.
  dynamic "hostpci" {
    for_each = var.gpu_mapping[*]

    content {
      device  = "hostpci0"
      mapping = hostpci.value
      pcie    = true
    }
  }

  network_device {
    bridge      = "vmbr0"
    vlan_id     = 20
    mac_address = local.mac
  }

  initialization {
    datastore_id = "zfs-fast"

    dns {
      domain  = local.domain
      servers = ["10.20.0.254"]
    }

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }

    user_account {
      username = "root"
      keys     = var.ssh_keys
    }
  }

  depends_on = [unifi_client.this]

  lifecycle {
    # A virtual machine without data disks can be rebuilt at any time.
    prevent_destroy = length(var.data_disks) > 0
    # Ansible manages the keys after creation (ADR 8).
    ignore_changes = [initialization[0].user_account]
  }
}
