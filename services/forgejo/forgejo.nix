{ config, ... }:
{
  networking.firewall.allowedTCPPorts = [
    2222 # Forgejo SSH
  ];

  sops.secrets.database_password_forgejo = {
    key = "database_password";
    sopsFile = ../../secrets/services/forgejo.yaml;
  };

  sops.templates.forgejo_environment.content = ''
    FORGEJO__database__PASSWD=${config.sops.placeholder.database_password_forgejo}
    POSTGRES_PASSWORD=${config.sops.placeholder.database_password_forgejo}
  '';
}