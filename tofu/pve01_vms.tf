# The download URL redirects to a nearby mirror.
resource "proxmox_download_file" "fedora_45_vm" {
  node_name    = local.node
  datastore_id = "assets"
  content_type = "import"
  url          = "https://download.fedoraproject.org/pub/fedora/linux/releases/45/Cloud/x86_64/images/Fedora-Cloud-Base-Generic-45-1.4.x86_64.qcow2"

  # From Fedora-Cloud-45-1.4-x86_64-CHECKSUM in the same directory.
  checksum           = "50bdc5e70f6a24f540932d15411c1c6ae9fcfa40fb990d876d83c5cc823b2ad0"
  checksum_algorithm = "sha256"
}

# Outbound mail relay (ADR 9).
module "smtp" {
  source = "./modules/fedora_vm"

  name        = "smtp"
  description = "Outbound mail relay, managed by OpenTofu."
  node        = local.node
  host_number = 15
  image_id    = proxmox_download_file.fedora_45_vm.id
  ssh_keys    = local.ssh_keys
  memory      = 1024
}

# Personal finance (Wealthfolio, ADR 14).
module "finance" {
  source = "./modules/fedora_vm"

  name        = "finance"
  description = "Personal finance (Wealthfolio), managed by OpenTofu."
  node        = local.node
  host_number = 40
  image_id    = proxmox_download_file.fedora_45_vm.id
  ssh_keys    = local.ssh_keys
  memory      = 1536

  data_disks = [
    { datastore = "zfs-fast", size = 4, ssd = true }, # /mnt/ssd
  ]
}

# Password manager (Vaultwarden, ADR 23).
module "passwords" {
  source = "./modules/fedora_vm"

  name        = "passwords"
  description = "Password manager (Vaultwarden), managed by OpenTofu."
  node        = local.node
  host_number = 45
  image_id    = proxmox_download_file.fedora_45_vm.id
  ssh_keys    = local.ssh_keys
  memory      = 1536

  data_disks = [
    { datastore = "zfs-fast", size = 4, ssd = true }, # /mnt/ssd
  ]
}

# Photo library (Immich, ADR 13).
module "photos" {
  source = "./modules/fedora_vm"

  name             = "photos"
  description      = "Photo library (Immich), managed by OpenTofu."
  node             = local.node
  host_number      = 25
  image_id         = proxmox_download_file.fedora_45_vm.id
  ssh_keys         = local.ssh_keys
  cores            = 4
  memory           = 8192
  gpu_mapping      = proxmox_hardware_mapping_pci.gpu.name
  system_disk_size = 16

  data_disks = [
    { datastore = "zfs-fast", size = 20, ssd = true },   # /mnt/ssd
    { datastore = "zfs-bulk", size = 250, ssd = false }, # /mnt/hdd
  ]
}
