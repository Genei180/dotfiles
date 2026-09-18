{ config, ... }:
{
  sops.secrets.rcon_password.sopsFile = ../../secrets/services/minecraft.yaml;

  sops.templates.minecraft_environment.content = ''
    RCON_PASSWORD=${config.sops.placeholder.rcon_password}
  '';
}