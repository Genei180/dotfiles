{ config, lib, pkgs, ... }:
let
   containerServices = [ "traefik" "nextcloud" "mealie" "home-assistant" "blog" ];

   forEachService = cmd: ''
     for service in ${toString containerServices}; do
       echo "${cmd} $service..."
       cd "$service"
       ${cmd}
       cd ..
     done
   '';
in
{
    systemd.services."autostart-container-services" = {
      description = "Autostart all Podman Compose services";
       after = [ "network-online.target" "podman.service" "sops-nix.service" ];
       requires = [ "sops-nix.service" ];
       wants = [ "network-online.target" "podman.service" ];
      wantedBy = [ "multi-user.target" ];
      path = [ pkgs.podman pkgs.podman-compose pkgs.coreutils pkgs.bash ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = "root";
        WorkingDirectory = "/root/dotfiles/services";

        ExecStart = pkgs.writeShellScript "start-podman-compose" ''
          set -e
          ${forEachService "${pkgs.podman-compose}/bin/podman-compose up --detach || true"}
          echo "All services started."
        '';

        ExecStop = pkgs.writeShellScript "stop-podman-compose" ''
          ${forEachService "${pkgs.podman-compose}/bin/podman-compose down || true"}
          echo "All services stopped."
        '';
      };
    };

    systemd.services."podman-compose-auto-update" = {
      description = "Auto-update Podman Compose containers";
      after = [ "network-online.target" "podman.service" ];
      wants = [ "network-online.target" "podman.service" ];
      path = [ pkgs.podman pkgs.podman-compose pkgs.coreutils pkgs.bash ];

      serviceConfig = {
        Type = "oneshot";
        User = "root";
        WorkingDirectory = "/root/dotfiles/services";

        ExecStart = pkgs.writeShellScript "update-podman-compose" ''
          set -e

          for service in ${toString containerServices}; do
            echo "Updating $service..."
            cd "$service"

            ${pkgs.podman-compose}/bin/podman-compose pull
            ${pkgs.podman-compose}/bin/podman-compose up -d

            cd ..
          done

          echo "All services updated."

          # Remove stopped containers
          ${pkgs.podman}/bin/podman container prune -f

          # Remove unused images (safe)
          ${pkgs.podman}/bin/podman image prune -f

         echo "Cleanup completed."
       '';
      };
   };

  systemd.timers."podman-compose-auto-update" = {
    wantedBy = [ "timers.target" ];

    timerConfig = {
      # Run daily at 3:15 
      OnCalendar = "*-*-* 03:15:00";
      Persistent = true;
      RandomizedDelaySec = "10m";
    };
  };   
}

