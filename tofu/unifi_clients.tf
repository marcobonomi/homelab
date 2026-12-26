# DHCP reservations that other code relies on. The remaining ones are managed in the UniFi UI.

resource "unifi_client" "haos" {
  mac      = var.mac_haos
  name     = "HAOS"
  fixed_ip = "10.20.0.110"
}

resource "unifi_client" "netbird_server" {
  mac      = var.mac_netbird_server
  fixed_ip = "10.100.0.10"
}

resource "unifi_client" "pbs" {
  mac      = var.mac_pbs
  fixed_ip = "10.40.0.30"
}

resource "unifi_client" "photos" {
  mac              = proxmox_virtual_environment_container.photos.network_interface[0].mac_address
  fixed_ip         = "10.20.0.30"
  local_dns_record = "photos.server.internal.marcobonomi.com"
}

resource "unifi_client" "pve01" {
  mac              = var.mac_pve01
  name             = "PVE01"
  fixed_ip         = "10.40.0.10"
  local_dns_record = "pve01.mgmt.internal.marcobonomi.com"

  # The Proxmox provider reaches the host through this DNS name.
  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_client" "vaultwarden" {
  mac      = var.mac_vaultwarden
  fixed_ip = "10.20.0.20"
}
