resource "unifi_port_forward" "netbird_https" {
  destination_ips = [
    {
      destination_ip = "any"
      interface      = "wan"
    },
    {
      destination_ip = "any"
      interface      = "wan2"
    },
  ]
  forward = {
    ip   = "10.100.0.10"
    port = "443"
  }
  name     = "netbird-https"
  protocol = "tcp"
  wan = {
    port = "443"
  }

  # The console stores "all", which the provider reads but does not accept in code.
  lifecycle {
    ignore_changes = [wan.interface]
  }
}

resource "unifi_port_forward" "netbird_stun" {
  destination_ips = [
    {
      destination_ip = "any"
      interface      = "wan"
    },
    {
      destination_ip = "any"
      interface      = "wan2"
    },
  ]
  forward = {
    ip   = "10.100.0.10"
    port = "3478"
  }
  name     = "netbird-stun"
  protocol = "udp"
  wan = {
    port = "3478"
  }

  # The console stores "all", which the provider reads but does not accept in code.
  lifecycle {
    ignore_changes = [wan.interface]
  }
}
