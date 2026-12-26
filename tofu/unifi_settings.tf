# Only the settings chosen on purpose; the other sections are managed in the UniFi UI.
resource "unifi_setting" "this" {
  # Lets clients and Home Assistant discover the IOT devices.
  mdns = {
    mode        = "all"
    enabled_for = "some"
    enabled_for_network_ids = [
      unifi_network.client.id,
      unifi_network.server.id,
      unifi_network.iot.id,
    ]
  }

  teleport = {
    enabled = false
  }

  usg = {
    upnp = {
      enabled = false
    }
  }
}
