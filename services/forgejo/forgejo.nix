{ config, ... }:
{
  networking.firewall.allowedTCPPorts = [
    2222 # Forgejo SSH
  ];

  # Podman DNATs host port 2222 to Forgejo's container address.  Strict
  # reverse-path filtering can drop packets after that translation; loose
  # mode retains source-route validation while permitting the forwarded flow.
  networking.firewall.checkReversePath = "loose";

  sops.secrets.database_password_forgejo = {
    key = "database_password";
    sopsFile = ../../secrets/services/forgejo.yaml;
  };

  sops.templates.forgejo_environment.content = ''
    FORGEJO__database__PASSWD=${config.sops.placeholder.database_password_forgejo}
    POSTGRES_PASSWORD=${config.sops.placeholder.database_password_forgejo}
  '';
}