{ config, ... }:
{
  sops.secrets.opendiving_secret_key = {
    key = "secret_key";
    sopsFile = ../../secrets/services/opendiving.yaml;
  };

  sops.secrets.opendiving_postgres_password = {
    key = "postgres_password";
    sopsFile = ../../secrets/services/opendiving.yaml;
  };

  sops.secrets.opendiving_smtp_host = {
    key = "smtp_host";
    sopsFile = ../../secrets/services/blog.yaml;
  };

  sops.secrets.opendiving_smtp_username = {
    key = "smtp_user";
    sopsFile = ../../secrets/services/blog.yaml;
  };

  sops.secrets.opendiving_smtp_password = {
    key = "smtp_password";
    sopsFile = ../../secrets/services/blog.yaml;
  };

  sops.templates.opendiving_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/opendiving_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
      SECRET_KEY=${config.sops.placeholder.opendiving_secret_key}
      POSTGRES_PASSWORD=${config.sops.placeholder.opendiving_postgres_password}
      SMTP_HOST=${config.sops.placeholder.opendiving_smtp_host}
      SMTP_PORT=587
      SMTP_USERNAME=${config.sops.placeholder.opendiving_smtp_username}
      SMTP_PASSWORD=${config.sops.placeholder.opendiving_smtp_password}
      EMAIL_FROM_ADDRESS=info@genei180.de
    '';
  };

  systemd.tmpfiles.rules = [
    "d /mnt/disk/opendiving/postgres 0700 ${config.services.rootlessCompose.user} users -"
    "d /mnt/disk/opendiving/files 0700 ${config.services.rootlessCompose.user} users -"
    "d /mnt/disk/opendiving/redis 0700 ${config.services.rootlessCompose.user} users -"
  ];
}