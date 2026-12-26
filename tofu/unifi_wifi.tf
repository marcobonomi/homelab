data "unifi_client_qos_rate" "default" {
  name = "Default"
}

# passphrase_wo is never written to the state. It is sent when a network is created; to rotate it, also set
# passphrase_wo_version or raise it.
resource "unifi_wlan" "iot" {
  name           = var.wifi_iot_ssid
  network_id     = unifi_network.iot.id
  user_group_id  = data.unifi_client_qos_rate.default.id
  security       = "wpapsk"
  passphrase_wo  = var.wifi_iot_passphrase
  wlan_bands     = ["2g", "5g"]
  bss_transition = false
  no2ghz_oui     = false

  lifecycle {
    prevent_destroy = true
  }
}
