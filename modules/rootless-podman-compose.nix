{ config, lib, pkgs, ... }:
let
  cfg = config.services.rootlessCompose;

  composeStacks = pkgs.writeShellScript "podman-compose-stacks" ''
    set -euo pipefail

    action="$1"

    for service in ${lib.escapeShellArgs cfg.managedStacks}; do
      echo "$action $service..."
      cd ${lib.escapeShellArg cfg.serviceRoot}/"$service"

      case "$action" in
        start)
          ${pkgs.podman-compose}/bin/podman-compose up --detach
          ;;
        stop)
          ${pkgs.podman-compose}/bin/podman-compose down
          ;;
        update)
          ${pkgs.podman-compose}/bin/podman-compose pull
          ${pkgs.podman-compose}/bin/podman-compose up --detach
          ;;
        *)
          echo "Unknown action: $action" >&2
          exit 2
          ;;
      esac
    done

    if [ "$action" = update ]; then
      ${pkgs.podman}/bin/podman container prune --force
      ${pkgs.podman}/bin/podman image prune --force
    fi
  '';
in
{
  options.services.rootlessCompose = {
    enable = lib.mkEnableOption "rootless Podman Compose stack management";

    user = lib.mkOption {
      type = lib.types.str;
      default = "podman-services";
      description = "User that owns the rootless Podman containers and networks.";
    };

    serviceRoot = lib.mkOption {
      type = lib.types.str;
      description = "Directory containing the managed Compose stack directories.";
    };

    secretsDir = lib.mkOption {
      type = lib.types.str;
      default = "/run/podman-compose-secrets";
      description = "Stable runtime directory for SOPS-rendered Compose secrets.";
    };

    managedStacks = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Compose stack directories to start and update.";
    };

    requiredMounts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Mount points that must be available before Compose stack lifecycle actions run.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.${cfg.user} = {
      isNormalUser = true;
      description = "Rootless Podman service account";
      home = "/var/lib/${cfg.user}";
      createHome = true;
      linger = true;
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.secretsDir} 0755 root root -"
    ];

  # Custom sops template paths are installed during activation, before the
  # next boot's tmpfiles pass. Ensure their parent exists on the first switch.
  system.activationScripts.podmanComposeSecretsDir = {
    deps = [ "specialfs" ];
    text = ''
      install -d -m 0755 -o root -g root ${lib.escapeShellArg cfg.secretsDir}
    '';
  };
  system.activationScripts.setupSecrets.deps = [ "podmanComposeSecretsDir" ];

  # These are systemd *user* units. They run in the dedicated account's rootless Podman
  # namespace, rather than creating a second root-owned set of containers.
  systemd.user.services.podman-compose-stacks = {
    description = "Start managed rootless Podman Compose stacks";
    unitConfig = {
      ConditionUser = cfg.user;
      RequiresMountsFor = [ cfg.serviceRoot ] ++ cfg.requiredMounts;
    };
    wantedBy = [ "default.target" ];
    after = [ "podman.socket" "podman-proxy-network.service" ];
    requires = [ "podman.socket" "podman-proxy-network.service" ];
    # Podman needs newuidmap/newgidmap from shadow for this rootless service
    # account's subordinate UID/GID ranges.
    path = [ pkgs.podman pkgs.podman-compose pkgs.shadow pkgs.coreutils pkgs.bash ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      WorkingDirectory = cfg.serviceRoot;
      # A bad image pull or Compose dependency must fail visibly rather than
      # blocking every NixOS activation indefinitely.
      TimeoutStartSec = "5min";
    };

    script = ''
      # Require the rootless Podman API socket before Traefik bind-mounts it.
      for _ in $(seq 1 30); do
        [ -S "$XDG_RUNTIME_DIR/podman/podman.sock" ] && break
        sleep 1
      done
      [ -S "$XDG_RUNTIME_DIR/podman/podman.sock" ] || {
        echo "Timed out waiting for the rootless Podman socket" >&2
        exit 1
      }

      for secret in \
        ${cfg.secretsDir}/nextcloud_environment \
         ${cfg.secretsDir}/opendiving_environment \
         ${cfg.secretsDir}/immich_environment \
        ${cfg.secretsDir}/mealie_environment \
         ${cfg.secretsDir}/continuwuity.toml \
         ${cfg.secretsDir}/mautrix-whatsapp-config.yaml \
        ${cfg.secretsDir}/zigbee2mqtt_environment \
        ${cfg.secretsDir}/blog_environment \
        ${cfg.secretsDir}/forgejo_environment \
        ${cfg.secretsDir}/minecraft_environment \
        ${cfg.secretsDir}/pihole_environment \
        ${cfg.secretsDir}/vaultwarden_environment \
        ${cfg.secretsDir}/authelia_configuration.yml \
        ${cfg.secretsDir}/authelia_users.yml; do
        for _ in $(seq 1 120); do
          [ -r "$secret" ] && break
          sleep 1
        done
        [ -r "$secret" ] || {
          echo "Timed out waiting for rendered secret: $secret" >&2
          exit 1
        }
      done

      ${composeStacks} start
    '';
  };

  systemd.user.services.podman-compose-auto-update = {
    description = "Update managed rootless Podman Compose stacks";
    unitConfig = {
      ConditionUser = cfg.user;
      RequiresMountsFor = [ cfg.serviceRoot ] ++ cfg.requiredMounts;
    };
    after = [ "podman-compose-stacks.service" ];
    requires = [ "podman-compose-stacks.service" ];
    path = [ pkgs.podman pkgs.podman-compose pkgs.shadow pkgs.coreutils pkgs.bash ];

    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = cfg.serviceRoot;
    };

    script = ''
      ${composeStacks} update
    '';
  };

  systemd.user.services.podman-compose-stacks-stop = {
    description = "Stop managed rootless Podman Compose stacks";
    unitConfig = {
      ConditionUser = cfg.user;
      RequiresMountsFor = [ cfg.serviceRoot ] ++ cfg.requiredMounts;
    };
    after = [ "podman-compose-stacks.service" ];
    path = [ pkgs.podman pkgs.podman-compose pkgs.shadow pkgs.coreutils pkgs.bash ];

    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = cfg.serviceRoot;
    };

    script = ''
      ${composeStacks} stop
    '';
  };

  systemd.user.timers.podman-compose-auto-update = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 03:15:00";
      Persistent = true;
      RandomizedDelaySec = "10m";
    };
  };
  };
}
