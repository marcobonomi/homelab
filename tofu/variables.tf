variable "state_passphrase" {
  description = "Passphrase for state and plan encryption, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "mac_haos" {
  description = "MAC address of the Home Assistant VM, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "mac_netbird" {
  description = "MAC address of the NetBird peer in the NETBIRD network, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "mac_pc_marco" {
  description = "MAC address of the admin PC, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}
