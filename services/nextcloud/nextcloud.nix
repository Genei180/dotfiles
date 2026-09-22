{ config, ... }:
{
  sops.secrets.database_password_nextcloud = {
    key = "database_password";
    sopsFile = ../../secrets/services/nextcloud.yaml;
  };

  sops.templates.nextcloud_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/nextcloud_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    MYSQL_PASSWORD=${config.sops.placeholder.database_password_nextcloud}
    '';
  };
}
