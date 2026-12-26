resource "unifi_network" "client" {
  auto_scale = false
  dhcp_guarding = {
    enabled = true
    servers = ["10.10.0.254"]
  }
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "10.10.0.10"
    stop                = "10.10.0.239"
    time_offset_enabled = false
    wins = {
      enabled = false
    }
  }
  domain_name     = "client.internal.marcobonomi.com"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases                   = []
    client_address_assignment = "slaac"
    interface_type            = "static"
    pd = {
      auto_prefixid_enabled = false
    }
    ra = {
      enabled  = true
      priority = "medium"
    }
    setting_preference = "manual"
    static_subnet      = "fdaa:037c:aac1:10::fe/64"
  }
  lte_lan             = true
  multicast_dns       = true
  name                = "CLIENT"
  network_isolation   = false
  purpose             = "corporate"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.10.0.254/24"
  third_party_gateway = false
  upnp_lan_enabled    = false
  vlan                = 10

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "guest" {
  auto_scale = false
  dhcp_guarding = {
    enabled = true
    servers = ["10.90.0.254"]
  }
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "10.90.0.10"
    stop                = "10.90.0.239"
    time_offset_enabled = false
    wins = {
      enabled = false
    }
  }
  domain_name     = "guest.internal.marcobonomi.com"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases        = []
    interface_type = "none"
    pd = {
      auto_prefixid_enabled = false
    }
    ra = {
      enabled = false
    }
    setting_preference = "manual"
  }
  lte_lan             = true
  multicast_dns       = false
  name                = "GUEST"
  network_isolation   = false
  purpose             = "guest"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.90.0.254/24"
  third_party_gateway = false
  upnp_lan_enabled    = false
  vlan                = 90

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "iot" {
  auto_scale = false
  dhcp_guarding = {
    enabled = true
    servers = ["10.30.0.254"]
  }
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "10.30.0.10"
    stop                = "10.30.0.239"
    time_offset_enabled = false
    wins = {
      enabled = false
    }
  }
  domain_name     = "iot.internal.marcobonomi.com"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases                   = []
    client_address_assignment = "slaac"
    interface_type            = "static"
    pd = {
      auto_prefixid_enabled = false
    }
    ra = {
      enabled  = true
      priority = "medium"
    }
    setting_preference = "manual"
    static_subnet      = "fdaa:037c:aac1:30::fe/64"
  }
  lte_lan             = true
  multicast_dns       = true
  name                = "IOT"
  network_isolation   = false
  purpose             = "corporate"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.30.0.254/24"
  third_party_gateway = false
  upnp_lan_enabled    = false
  vlan                = 30

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "mgmt" {
  auto_scale = false
  dhcp_guarding = {
    enabled = true
    servers = ["10.40.0.254"]
  }
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "10.40.0.200"
    stop                = "10.40.0.239"
    time_offset_enabled = false
    wins = {
      enabled = false
    }
  }
  domain_name     = "mgmt.internal.marcobonomi.com"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases                   = []
    client_address_assignment = "slaac"
    interface_type            = "static"
    pd = {
      auto_prefixid_enabled = false
    }
    ra = {
      enabled  = true
      priority = "medium"
    }
    setting_preference = "manual"
    static_subnet      = "fdaa:037c:aac1:40::fe/64"
  }
  lte_lan             = true
  multicast_dns       = false
  name                = "MGMT"
  network_isolation   = false
  purpose             = "corporate"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.40.0.254/24"
  third_party_gateway = false
  upnp_lan_enabled    = false
  vlan                = 40

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "server" {
  auto_scale = false
  dhcp_guarding = {
    enabled = true
    servers = ["10.20.0.254"]
  }
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "10.20.0.200"
    stop                = "10.20.0.239"
    time_offset_enabled = false
    wins = {
      enabled = false
    }
  }
  domain_name     = "server.internal.marcobonomi.com"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases                   = []
    client_address_assignment = "slaac"
    interface_type            = "static"
    pd = {
      auto_prefixid_enabled = false
    }
    ra = {
      enabled  = true
      priority = "medium"
    }
    setting_preference = "manual"
    static_subnet      = "fdaa:037c:aac1:20::fe/64"
  }
  lte_lan             = true
  multicast_dns       = true
  name                = "SERVER"
  network_isolation   = false
  purpose             = "corporate"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.20.0.254/24"
  third_party_gateway = false
  upnp_lan_enabled    = false
  vlan                = 20

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "netbird" {
  auto_scale      = false
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases        = []
    interface_type = "none"
    pd = {
      auto_prefixid_enabled = false
    }
    ra = {
      enabled = false
    }
    setting_preference = "manual"
  }
  lte_lan             = true
  multicast_dns       = false
  name                = "NETBIRD"
  network_isolation   = false
  purpose             = "corporate"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.99.0.1/30"
  third_party_gateway = false
  upnp_lan_enabled    = false
  vlan                = 99

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "dmz" {
  auto_scale = false
  dhcp_guarding = {
    enabled = true
    servers = ["10.100.0.254"]
  }
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = true
      servers = ["1.1.1.1", "1.0.0.1"]
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "10.100.0.240"
    stop                = "10.100.0.249"
    time_offset_enabled = false
    wins = {
      enabled = false
    }
  }
  domain_name     = "dmz.internal.marcobonomi.com"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases        = []
    interface_type = "none"
    pd = {
      auto_prefixid_enabled = false
    }
    ra = {
      enabled = false
    }
    setting_preference = "manual"
  }
  lte_lan             = true
  multicast_dns       = false
  name                = "DMZ"
  network_isolation   = false
  purpose             = "corporate"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.100.0.254/24"
  third_party_gateway = false
  upnp_lan_enabled    = false
  vlan                = 100

  lifecycle {
    prevent_destroy = true
  }
}

resource "unifi_network" "default" {
  auto_scale = false
  dhcp_guarding = {
    enabled = true
    servers = ["10.0.0.254"]
  }
  dhcp_server = {
    boot = {
      enabled = false
    }
    conflict_checking = true
    dns = {
      enabled = false
    }
    enabled         = true
    gateway_enabled = false
    leasetime       = "24h0m0s"
    ntp = {
      enabled = false
    }
    start               = "10.0.0.10"
    stop                = "10.0.0.239"
    time_offset_enabled = false
    wins = {
      enabled = false
    }
  }
  domain_name     = "default.internal.marcobonomi.com"
  enabled         = true
  gateway_type    = "default"
  igmp_snooping   = false
  internet_access = true
  ipv6 = {
    aliases                   = []
    client_address_assignment = "slaac"
    interface_type            = "none"
    pd = {
      auto_prefixid_enabled = false
      start                 = "::2"
      stop                  = "::7d1"
    }
    ra = {
      enabled            = true
      preferred_lifetime = "4h0m0s"
      priority           = "high"
    }
    setting_preference = "auto"
  }
  lte_lan             = true
  multicast_dns       = false
  name                = "Default"
  network_isolation   = false
  purpose             = "corporate"
  setting_preference  = "manual"
  site                = "default"
  subnet              = "10.0.0.254/24"
  third_party_gateway = false
  upnp_lan_enabled    = false

  lifecycle {
    prevent_destroy = true
  }
}
