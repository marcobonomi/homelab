provider "proxmox" {
  endpoint = "https://pve01.mgmt.internal.marcobonomi.com:8006/"
}

data "proxmox_version" "this" {}

output "proxmox_version" {
  value = data.proxmox_version.this.version
}
