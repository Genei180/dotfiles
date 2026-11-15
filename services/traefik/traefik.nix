{ config, lib, pkgs, ... }:
{
  networking.firewall.allowedTCPPorts = [
    80 # Traefik HTTP
    81 # Traefik external HTTP
    443 # Traefik HTTPS
    444 # Traefik external HTTPS
    8080 # Traefik dashboard
  ];

  # Rootless container UID/GID 0 maps to the rootless service account's real
  # host UID/GID. Keep these existing persistent directories writable without
  # removing ACME certificates or Authelia's SQLite state.
  systemd.tmpfiles.rules = [
    "d /mnt/disk/traefik/letsencrypt 0700 ${config.services.rootlessCompose.user} users -"
    "d /mnt/disk/authelia/config 0755 ${config.services.rootlessCompose.user} users -"
  ];

  sops.secrets.jwt_secret.sopsFile = ../../secrets/services/traefik.yaml;
  sops.secrets.session_secret.sopsFile = ../../secrets/services/traefik.yaml;
  sops.secrets.storage_encryption_key.sopsFile = ../../secrets/services/traefik.yaml;
  sops.secrets.authelia_password_hash.sopsFile = ../../secrets/services/traefik.yaml;

  sops.templates.authelia_users = {
    path = "${config.services.rootlessCompose.secretsDir}/authelia_users.yml";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
      users:
        authelia:
          disabled: true
          displayname: "Test User"
          password: ${config.sops.placeholder.authelia_password_hash}
          email: authelia@authelia.com
          groups:
            - admins
            - dev
    '';
  };

  sops.templates.authelia_configuration = {
    path = "${config.services.rootlessCompose.secretsDir}/authelia_configuration.yml";
    owner = config.services.rootlessCompose.user;
    mode = "0400";
    content = ''
      host: 0.0.0.0
      port: 9091
      theme: dark

      jwt_secret: ${config.sops.placeholder.jwt_secret}

      authentication_backend:
        file:
          path: /secrets/users.yml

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

  # Rootless Podman networks are per user. All public Compose stacks use this
  # external network so Traefik can discover their labels and reach them.
  systemd.user.services.podman-proxy-network = {
    description = "Create the rootless Podman proxy network";
    unitConfig.ConditionUser = config.services.rootlessCompose.user;
    after = [ "podman.socket" ];
    requires = [ "podman.socket" ];
    # Network creation needs newuidmap/newgidmap for rootless namespaces.
    path = [ pkgs.podman pkgs.shadow ];

    serviceConfig.Type = "oneshot";
    script = ''
      if ! podman network exists proxy; then
        podman network create proxy
      fi
    '';
  };
}
