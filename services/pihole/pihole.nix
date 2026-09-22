{ config, ... }:
{
  networking.firewall = {
    allowedTCPPorts = [
      53 # DNS
      8082 # Pi-hole web interface
    ];
    allowedUDPPorts = [
      53 # DNS
    ];
  };

  sops.secrets.web_password_pihole = {
    key = "web_password";
    sopsFile = ../../secrets/services/pihole.yaml;
  };

  sops.templates.pihole_environment = {
    path = "${config.services.rootlessCompose.secretsDir}/pihole_environment";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
    FTLCONF_webserver_api_password=${config.sops.placeholder.web_password_pihole}
    '';
  };
}