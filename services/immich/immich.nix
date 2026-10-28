{ config, ... }:
{
  sops.secrets.database_password_immich = {
    key = "database_password";
    sopsFile = ../../secrets/services/immich.yaml;
  };

  sops.templates.immich_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/immich_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    TZ=Europe/Berlin
    DB_PASSWORD=${config.sops.placeholder.database_password_immich}
    DB_USERNAME=postgres
    DB_DATABASE_NAME=immich
    POSTGRES_PASSWORD=${config.sops.placeholder.database_password_immich}
    POSTGRES_USER=postgres
    POSTGRES_DB=immich
    POSTGRES_INITDB_ARGS=--data-checksums
    '';
  };
}