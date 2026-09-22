{ config, ... }:
{
  sops.secrets.admin_token.sopsFile = ../../secrets/services/vaultwarden.yaml;

  sops.templates.vaultwarden_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/vaultwarden_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    ADMIN_TOKEN=${config.sops.placeholder.admin_token}
    '';
  };
}