{ config, ... }:
{
  sops.secrets.web_password_pihole = {
    key = "web_password";
    sopsFile = ./pihole.yaml;
  };

  sops.templates.pihole_environment.content = ''
    FTLCONF_webserver_api_password=${config.sops.placeholder.web_password_pihole}
  '';
}