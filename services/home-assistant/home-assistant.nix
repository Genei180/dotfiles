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
