terraform {
  required_providers {
    proxmox = {
      source = "bpg/proxmox"
    }
    random = {
      source = "hashicorp/random"
    }
    unifi = {
      source = "ubiquiti-community/unifi"
    }
  }
}
