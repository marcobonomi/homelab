resource "unifi_firewall_zone" "netbird" {
  name        = "Netbird"
  network_ids = [unifi_network.netbird.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "hotspot" {
  name        = "Hotspot"
  network_ids = [unifi_network.guest.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "internal" {
  name        = "Internal"
  network_ids = [unifi_network.default.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "clients" {
  name        = "Clients"
  network_ids = [unifi_network.client.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "management" {
  name        = "Management"
  network_ids = [unifi_network.mgmt.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "dmz" {
  name        = "Dmz"
  network_ids = [unifi_network.dmz.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "servers" {
  name        = "Servers"
  network_ids = [unifi_network.server.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_firewall_zone" "iot" {
  name        = "IoT"
  network_ids = [unifi_network.iot.id]
  site        = "default"

  lifecycle {
    prevent_destroy = true
  }
}
