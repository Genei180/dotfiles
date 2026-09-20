{ config, ... }:
{
  networking.firewall.allowedTCPPorts = [
    80 # Traefik HTTP
    81 # Traefik external HTTP
    443 # Traefik HTTPS
    444 # Traefik external HTTPS
    8080 # Traefik dashboard
  ];

  sops.secrets.jwt_secret.sopsFile = ../../secrets/services/traefik.yaml;
  sops.secrets.session_secret.sopsFile = ../../secrets/services/traefik.yaml;
  sops.secrets.storage_encryption_key.sopsFile = ../../secrets/services/traefik.yaml;

  sops.templates.authelia_configuration = {
    path = "/run/secrets/authelia-configuration.yml";
    content = ''
      host: 0.0.0.0
      port: 9091
      theme: dark

      jwt_secret: ${config.sops.placeholder.jwt_secret}

      authentication_backend:
        file:
          path: /config/users.yml

      access_control:
        default_policy: deny
        rules:
          - domain: "*.genei180.de"
            policy: one_factor

      session:
        name: authelia_session
        secret: ${config.sops.placeholder.session_secret}
        expiration: 3600
        domain: genei180.de

      storage:
        local:
          path: /config/db.sqlite3
        encryption_key: ${config.sops.placeholder.storage_encryption_key}

      notifier:
        filesystem:
          filename: /config/notification.txt
    '';
  };
}
