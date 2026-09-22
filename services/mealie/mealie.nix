{ config, ... }:
{
  sops.secrets.database_password_mealie = {
    key = "database_password";
    sopsFile = ../../secrets/services/mealie.yaml;
  };

  sops.templates.mealie_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/mealie_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    POSTGRES_PASSWORD=${config.sops.placeholder.database_password_mealie}
    '';
  };
}