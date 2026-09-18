{ config, ... }:
{
  sops.secrets.database_password_mealie = {
    key = "database_password";
    sopsFile = ../../secrets/services/mealie.yaml;
  };

  sops.templates.mealie_environment.content = ''
    POSTGRES_PASSWORD=${config.sops.placeholder.database_password_mealie}
  '';
}