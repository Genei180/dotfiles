{ config, ... }:
{
  networking.firewall.allowedTCPPorts = [
    25565 # Minecraft Server
  ];

  sops.secrets.rcon_password.sopsFile = ../../secrets/services/minecraft.yaml;

  sops.templates.minecraft_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/minecraft_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    RCON_PASSWORD=${config.sops.placeholder.rcon_password}
    '';
  };
}