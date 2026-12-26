data "unifi_client_qos_rate" "default" {
  name = "Default"
}

data "unifi_ap_group" "default" {
  name = "All APs"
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

  # The controller refuses to create a Wi-Fi network without an AP group:
  # https://github.com/ubiquiti-community/terraform-provider-unifi/issues/806
  ap_group = {
    ids = [data.unifi_ap_group.default.id]
  }

  lifecycle {
    prevent_destroy = true
  }
}
