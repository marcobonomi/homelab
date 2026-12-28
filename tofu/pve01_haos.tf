# Home automation (Home Assistant OS).
# Not a Fedora virtual machine: it needs UEFI and ignores cloud-init, so it does not use the module fedora_vm.

# Proxmox VE does not decompress images to import, and only the OVA is published uncompressed.
# Used only at creation: Home Assistant OS updates itself afterwards.
resource "proxmox_download_file" "haos" {
  node_name    = local.node
  datastore_id = "assets"
  content_type = "import"
  url          = "https://github.com/home-assistant/operating-system/releases/download/18.4/haos_ova-18.4.ova"

  # Digest of the release asset on GitHub.
  checksum           = "36c96bbbaa864e80d9b2c4e27f34d514c4b6a472683ca4786d2b8a5b9ceb4e6b"
  checksum_algorithm = "sha256"
}

# An API token cannot attach a USB device directly, only through a mapping.
resource "proxmox_hardware_mapping_usb" "zigbee" {
  name    = "zigbee"
  comment = "Zigbee adapter, managed by OpenTofu."

  map = [
    {
      node = local.node
      id   = "10c4:ea60"
    },
  ]
}

resource "proxmox_virtual_environment_vm" "haos" {
  name        = "homeassistant"
  description = "Home automation (Home Assistant OS), managed by OpenTofu."

  node_name     = local.node
  vm_id         = 2020
  pool_id       = "tofu"
  on_boot       = true
  protection    = true
  machine       = "q35"
  bios          = "ovmf"
  scsi_hardware = "virtio-scsi-single"

  # The agent is in the image, but a plan must not wait for it when the guest is down.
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
    cores = 4
    type  = "host"
  }

  memory {
    dedicated = 4096
  }

  # Home Assistant OS does not start with Secure Boot, so its keys are not enrolled.
  efi_disk {
    datastore_id      = "zfs-fast"
    type              = "4m"
    pre_enrolled_keys = false
  }

  # The only disk: it holds both the system and the data.
  disk {
    interface    = "scsi0"
    datastore_id = "zfs-fast"
    import_from  = "${proxmox_download_file.haos.id}/home-assistant.vmdk"
    size         = 32
    discard      = "on"
    ssd          = true
  }

  usb {
    mapping = proxmox_hardware_mapping_usb.zigbee.name
  }

  # The address of the hand-made virtual machine 1100, so its reservation and firewall policies still apply.
  # The two must never run at the same time.
  network_device {
    bridge      = "vmbr0"
    vlan_id     = 20
    mac_address = upper(var.mac_haos)
  }

  depends_on = [unifi_client.haos]

  lifecycle {
    prevent_destroy = true
  }
}
