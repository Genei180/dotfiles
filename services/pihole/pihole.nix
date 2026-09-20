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

  sops.templates.pihole_environment.content = ''
    FTLCONF_webserver_api_password=${config.sops.placeholder.web_password_pihole}
  '';
}