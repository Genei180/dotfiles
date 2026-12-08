{ config, lib, pkgs, ... }:
let
  cfg = config.services.podmanCompose;

  composeLifecycle = pkgs.writeShellScript "podman-compose-${cfg.name}" ''
    set -euo pipefail

    case "$1" in
      start)
        ${pkgs.podman-compose}/bin/podman-compose --project-name ${lib.escapeShellArg cfg.name} up --detach --remove-orphans
        ;;
      stop)
        ${pkgs.podman-compose}/bin/podman-compose --project-name ${lib.escapeShellArg cfg.name} down
        ;;
      update)
        ${pkgs.podman-compose}/bin/podman-compose --project-name ${lib.escapeShellArg cfg.name} pull
        ${pkgs.podman-compose}/bin/podman-compose --project-name ${lib.escapeShellArg cfg.name} up --detach --remove-orphans
        ;;
      *)
        echo "Unknown action: $1" >&2
        exit 2
        ;;
    esac
  '';
in
{
  options.services.podmanCompose = {
    enable = lib.mkEnableOption "a root-owned Podman Compose stack";

    name = lib.mkOption {
      type = lib.types.str;
      description = "Compose project name.";
    };

    composeFile = lib.mkOption {
      type = lib.types.path;
      description = "Checked-in Docker Compose compatible manifest.";
    };

    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      description = "Environment variables used for Compose interpolation.";
    };

    requiredMounts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Mount points that must be available before the stack starts.";
    };

    updateOnCalendar = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional systemd calendar expression for image updates.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.name != "";
        message = "services.podmanCompose.name must not be empty.";
      }
    ];

    systemd.services."podman-compose-${cfg.name}" = {
      description = "Podman Compose stack: ${cfg.name}";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" "podman.service" ];
      requires = [ "podman.service" ];
      unitConfig.RequiresMountsFor = cfg.requiredMounts;
      path = [ pkgs.podman pkgs.podman-compose pkgs.coreutils pkgs.bash ];
      environment = cfg.environment;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        WorkingDirectory = builtins.dirOf cfg.composeFile;
        TimeoutStartSec = "15min";
        ExecStart = "${composeLifecycle} start";
        ExecStop = "${composeLifecycle} stop";
      };
    };

    systemd.services."podman-compose-${cfg.name}-update" = lib.mkIf (cfg.updateOnCalendar != null) {
      description = "Update Podman Compose stack: ${cfg.name}";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" "podman.service" ];
      requires = [ "podman.service" ];
      unitConfig.RequiresMountsFor = cfg.requiredMounts;
      path = [ pkgs.podman pkgs.podman-compose pkgs.coreutils pkgs.bash ];
      environment = cfg.environment;
      serviceConfig = {
        Type = "oneshot";
        WorkingDirectory = builtins.dirOf cfg.composeFile;
        TimeoutStartSec = "15min";
        ExecStart = "${composeLifecycle} update";
      };
    };

    systemd.timers."podman-compose-${cfg.name}-update" = lib.mkIf (cfg.updateOnCalendar != null) {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = cfg.updateOnCalendar;
        Persistent = true;
        RandomizedDelaySec = "15m";
      };
    };
  };
}