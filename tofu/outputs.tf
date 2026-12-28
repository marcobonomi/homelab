data "proxmox_version" "this" {}

output "proxmox_version" {
  value = data.proxmox_version.this.version
}
