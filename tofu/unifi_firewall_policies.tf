# System zone, read only.
data "unifi_firewall_zone" "gateway" {
  name = "Gateway"
}

resource "unifi_firewall_policy" "allow_client_to_server_all" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.servers.id
  }
  ip_version = "BOTH"
  name       = "ALLOW CLIENT → SERVER | All"
  protocol   = "all"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.clients.id
  }
}

resource "unifi_firewall_policy" "allow_iot_to_haos_all" {
  action               = "ALLOW"
  create_allow_respond = false
  destination = {
    ips             = ["10.20.0.110"]
    matching_target = "IP"
    zone_id         = unifi_firewall_zone.servers.id
  }
  ip_version = "BOTH"
  name       = "ALLOW IoT → HAOS | All"
  protocol   = "all"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.iot.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_gw_dns" {
  action               = "ALLOW"
  create_allow_respond = false
  destination = {
    matching_target    = "ANY"
    port               = "53"
    port_matching_type = "SPECIFIC"
    zone_id            = data.unifi_firewall_zone.gateway.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → GW | DNS"
  protocol   = "tcp_udp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "allow_mgmt_to_server_smtp_relay" {
  action               = "ALLOW"
  create_allow_respond = true
  description          = "Keep in sync with relay_senders in ansible/smtp.yml (ADR 9)"
  destination = {
    ips                = ["10.20.0.15"]
    matching_target    = "IP"
    port               = "25"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.servers.id
  }
  ip_version = "IPV4"
  name       = "ALLOW MGMT → SERVER | SMTP relay"
  protocol   = "tcp"
  source = {
    ip_group_id     = unifi_firewall_group.relay_senders.id
    matching_target = "IP"
    zone_id         = unifi_firewall_zone.management.id
  }
}

resource "unifi_firewall_policy" "allow_client_to_netbird_wireguard" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.99.0.2"]
    matching_target    = "IP"
    port               = "51820"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.netbird.id
  }
  ip_version = "IPV4"
  name       = "ALLOW CLIENT → NETBIRD | WireGuard"
  protocol   = "udp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.clients.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_server_vaultwarden_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.20.0.20"]
    matching_target    = "IP"
    port               = "443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.servers.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → SERVER | Vaultwarden HTTPS"
  protocol   = "tcp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_server_passwords_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = [module.passwords.address]
    matching_target    = "IP"
    port               = "443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.servers.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → SERVER | Passwords HTTPS"
  protocol   = "tcp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "allow_client_to_dmz_netbird_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.100.0.10"]
    matching_target    = "IP"
    port               = "443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.dmz.id
  }
  ip_version = "IPV4"
  name       = "ALLOW CLIENT → DMZ | NetBird HTTPS"
  protocol   = "tcp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.clients.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_server_immich_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = [module.photos.address]
    matching_target    = "IP"
    port               = "443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.servers.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → SERVER | Immich HTTPS"
  protocol   = "tcp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "allow_client_to_iot_all" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    matching_target = "NETWORK"
    network_ids     = [unifi_network.iot.id]
    zone_id         = unifi_firewall_zone.iot.id
  }
  ip_version = "IPV4"
  name       = "ALLOW CLIENT → IOT | All"
  protocol   = "tcp_udp"
  source = {
    matching_target = "NETWORK"
    network_ids     = [unifi_network.client.id]
    zone_id         = unifi_firewall_zone.clients.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_server_home_assistant_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.20.0.110"]
    matching_target    = "IP"
    port               = "443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.servers.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → SERVER | Home Assistant HTTPS"
  protocol   = "tcp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "allow_client_to_dmz_netbird_stun" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.100.0.10"]
    matching_target    = "IP"
    port               = "3478"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.dmz.id
  }
  ip_version = "IPV4"
  name       = "ALLOW CLIENT → DMZ | NetBird STUN"
  protocol   = "udp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.clients.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_server_media_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.20.0.31"]
    matching_target    = "IP"
    port               = "443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.servers.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → SERVER | Media HTTPS"
  protocol   = "tcp"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "block_netbird_to_gw_all" {
  # The provider cannot order policies: the DNS exception must be created first.
  depends_on = [unifi_firewall_policy.allow_netbird_to_gw_dns]

  action               = "BLOCK"
  create_allow_respond = false
  destination = {
    matching_target = "ANY"
    zone_id         = data.unifi_firewall_zone.gateway.id
  }
  ip_version = "BOTH"
  name       = "BLOCK NETBIRD → GW | All"
  protocol   = "all"
  source = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_group" "relay_senders" {
  members = ["10.40.0.10", "10.40.0.30"]
  name    = "SMTP relay senders"
  type    = "address-group"
}

resource "unifi_firewall_policy" "allow_haos_to_iot_all" {
  action               = "ALLOW"
  create_allow_respond = false
  destination = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.iot.id
  }
  ip_version = "BOTH"
  name       = "ALLOW HAOS → IOT | All"
  protocol   = "all"
  source = {
    client_macs     = [var.mac_haos]
    matching_target = "CLIENT"
    zone_id         = unifi_firewall_zone.servers.id
  }
}

resource "unifi_firewall_policy" "allow_haos_to_mgmt_pve01_nut" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.40.0.10"]
    matching_target    = "IP"
    port               = "3493"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.management.id
  }
  ip_version = "BOTH"
  name       = "ALLOW HAOS → MGMT | PVE01 - NUT"
  protocol   = "all"
  source = {
    client_macs     = [var.mac_haos]
    matching_target = "CLIENT"
    zone_id         = unifi_firewall_zone.servers.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_dmz_netbird_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.100.0.10"]
    matching_target    = "IP"
    port               = "443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.dmz.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → DMZ | NetBird HTTPS"
  protocol   = "tcp"
  source = {
    client_macs     = [var.mac_netbird]
    matching_target = "CLIENT"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "allow_netbird_to_dmz_netbird_stun" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.100.0.10"]
    matching_target    = "IP"
    port               = "3478"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.dmz.id
  }
  ip_version = "IPV4"
  name       = "ALLOW NETBIRD → DMZ | NetBird STUN"
  protocol   = "udp"
  source = {
    client_macs     = [var.mac_netbird]
    matching_target = "CLIENT"
    zone_id         = unifi_firewall_zone.netbird.id
  }
}

resource "unifi_firewall_policy" "allow_pc_marco_to_dmz_netbird_ssh_https" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.100.0.10"]
    matching_target    = "IP"
    port               = "22,443"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.dmz.id
  }
  ip_version = "IPV4"
  name       = "ALLOW PC Marco → DMZ | NetBird SSH+HTTPS"
  protocol   = "tcp"
  source = {
    client_macs     = [var.mac_pc_marco]
    matching_target = "CLIENT"
    zone_id         = unifi_firewall_zone.clients.id
  }
}

# The only access from a client to the management network.
resource "unifi_firewall_policy" "allow_pc_marco_to_mgmt_all" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    matching_target = "ANY"
    zone_id         = unifi_firewall_zone.management.id
  }
  ip_version = "BOTH"
  name       = "ALLOW PC Marco → MGMT | All"
  protocol   = "all"
  source = {
    client_macs     = [var.mac_pc_marco]
    matching_target = "CLIENT"
    zone_id         = unifi_firewall_zone.clients.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_policy" "allow_pc_marco_to_netbird_ssh" {
  action               = "ALLOW"
  create_allow_respond = true
  destination = {
    ips                = ["10.99.0.2"]
    matching_target    = "IP"
    port               = "22"
    port_matching_type = "SPECIFIC"
    zone_id            = unifi_firewall_zone.netbird.id
  }
  ip_version = "IPV4"
  name       = "ALLOW PC Marco → NETBIRD | SSH"
  protocol   = "tcp"
  source = {
    client_macs     = [var.mac_pc_marco]
    matching_target = "CLIENT"
    zone_id         = unifi_firewall_zone.clients.id
  }
}
