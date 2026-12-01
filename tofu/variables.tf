variable "state_passphrase" {
  description = "Passphrase for state and plan encryption, from secrets.sops.yaml."
  type        = string
  sensitive   = true
}
