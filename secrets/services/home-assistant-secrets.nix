{ config, ... }:
{
  sops.secrets.mqtt_password.sopsFile = ./home-assistant.yaml;

  sops.templates.zigbee2mqtt_secrets.content = ''
    mqtt_password: ${config.sops.placeholder.mqtt_password}
  '';
}