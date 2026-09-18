{ config, ... }:
{
  sops.secrets.mqtt_password.sopsFile = ../../secrets/services/home-assistant.yaml;

  sops.templates.zigbee2mqtt_secrets.content = ''
    mqtt_password: ${config.sops.placeholder.mqtt_password}
  '';
}