# Only the settings chosen on purpose; the other sections are managed in the UniFi UI.
resource "unifi_setting" "this" {
  teleport = {
    enabled = false
  }

  usg = {
    upnp = {
      enabled = false
    }
  }
}
