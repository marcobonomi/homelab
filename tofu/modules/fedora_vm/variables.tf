variable "name" {
  description = "Name of the service, also used for the DNS record."
  type        = string
}

variable "description" {
  description = "Description shown in Proxmox VE."
  type        = string
}

variable "node" {
  description = "Proxmox VE node."
  type        = string
}

variable "host_number" {
  description = "Last octet of the address. It also sets the VMID, for example 40 gives 10.20.0.40 and 2040."
  type        = number
}

variable "image_id" {
  description = "Cloud image for the system disk, used only at creation."
  type        = string
}

variable "ssh_keys" {
  description = "Keys of root at creation; Ansible manages them afterwards (ADR 8)."
  type        = list(string)
}

variable "cores" {
  type    = number
  default = 1
}

variable "memory" {
  description = "Memory in MiB."
  type        = number
}

variable "gpu_mapping" {
  description = "Name of the PCI resource mapping to attach; the guest then needs the Ansible role gpu."
  type        = string
  default     = null
}

variable "system_disk_size" {
  description = "Size in GiB."
  type        = number
  default     = 8
}

variable "data_disks" {
  description = "Data disks, attached in order as scsi1, scsi2 and so on: append new ones, never insert or remove. Size in GiB."
  type = list(object({
    datastore = string
    size      = number
    ssd       = bool
  }))
  default = []
}
