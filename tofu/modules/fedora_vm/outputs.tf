output "address" {
  description = "IPv4 address of the virtual machine."
  value       = unifi_client.this.fixed_ip
}
