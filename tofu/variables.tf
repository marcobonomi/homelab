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

variable "mac_netbird_server" {
  description = "MAC address of the NetBird server in the DMZ network, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "mac_pbs" {
  description = "MAC address of the Proxmox Backup Server, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "mac_pve01" {
  description = "MAC address of the Proxmox VE host, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "mac_vaultwarden" {
  description = "MAC address of the Vaultwarden guest, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "wifi_iot_passphrase" {
  description = "Passphrase of the IOT Wi-Fi network, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "wifi_iot_ssid" {
  description = "SSID of the IOT Wi-Fi network, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "pbs_token_secret" {
  description = "Secret of the Proxmox Backup Server token pve01@pbs!backup, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}

variable "pbs_encryption_key" {
  description = "Backup encryption key: the content of /etc/pve/priv/storage/pbs.enc, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}
