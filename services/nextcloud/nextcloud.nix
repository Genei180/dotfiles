{ config, ... }:
{
  sops.secrets.database_password_nextcloud = {
    key = "database_password";
    sopsFile = ../../secrets/services/nextcloud.yaml;
  };

  sops.templates.nextcloud_environment.content = ''
    MYSQL_PASSWORD=${config.sops.placeholder.database_password_nextcloud}
  '';
}