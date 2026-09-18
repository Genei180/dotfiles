{ config, ... }:
{
  sops.secrets.admin_token.sopsFile = ./vaultwarden.yaml;

  sops.templates.vaultwarden_environment.content = ''
    ADMIN_TOKEN=${config.sops.placeholder.admin_token}
  '';
}