provider "proxmox" {
  endpoint = "https://pve01.mgmt.internal.marcobonomi.com:8006/"
}

provider "unifi" {
  api_url = "https://unifi.mgmt.internal.marcobonomi.com"
}
