resource "unifi_dns_record" "finance" {
  name        = "finance.server.internal.marcobonomi.com"
  record_type = "A"
  value       = "10.20.0.35"
}

resource "unifi_dns_record" "media" {
  name        = "*.media.server.internal.marcobonomi.com"
  record_type = "A"
  value       = "10.20.0.31"
}

resource "unifi_dns_record" "vaultwarden" {
  name        = "vaultwarden.server.internal.marcobonomi.com"
  record_type = "A"
  value       = "10.20.0.20"
}
