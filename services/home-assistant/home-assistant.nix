{ config, ... }:
{
  networking.firewall = {
    allowedTCPPorts = [
      8123 # Home Assistant
      8081 # Zigbee2MQTT
      8082 # OpenThread Border Router REST API
      8083 # OpenThread Border Router web UI
      8980 # OpenThread Border Router
      8981 # OpenThread Border Router
      5580 # Matter server
      1883 # MQTT
    ];
    allowedUDPPorts = [
      5353 # Multicast DNS for Thread
    ];
  };

  # Required for Home Assistant to commission Matter-over-Thread devices via hci0.
  hardware.bluetooth.enable = true;

  # OTBR routes IPv6 traffic between the infrastructure LAN (eth0) and the
  # Thread interface (wpan0). Keep accepting LAN router advertisements even
  # though this host also forwards IPv6 packets.
  boot.kernel.sysctl = {
    "net.ipv6.conf.all.forwarding" = 1;
    "net.ipv6.conf.default.forwarding" = 1;
    "net.ipv6.conf.eth0.accept_ra" = 2;
  };

  sops.secrets.mqtt_password.sopsFile = ../../secrets/services/home-assistant.yaml;

  sops.templates.zigbee2mqtt_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/zigbee2mqtt_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    ZIGBEE2MQTT_CONFIG_MQTT_PASSWORD=${config.sops.placeholder.mqtt_password}
    '';
  };
}
