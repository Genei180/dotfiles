{ config, lib, pkgs, ... }:
{
  systemd.services."autostart-container-services" = {
    description = "Autostart all Podman Compose services (Nextcloud, Vaultwarden, OSTicket)";
    after = [ "network-online.target" "podman.service" ];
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
            for service in traefik nextcloud mealie home-assistant blog; do
              echo "Starting $service..."
              cd "$service"
              ${pkgs.podman-compose}/bin/podman-compose up --detach || true
              cd ..
            done

            echo "All Podman Compose services started successfully."
         '';
         ExecStop = pkgs.writeShellScript "stop-podman-compose" ''
            for service in traefik nextcloud mealie home-assistant blog; do
              echo "Stopping $service..."
              cd "$service"
              ${pkgs.podman-compose}/bin/podman-compose down || true
              cd ..
            done
        '';
    };
  };
}
