
# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

let
  rootlessStorageConf = graphroot: pkgs.writeText "storage.conf" ''
    [storage]
    driver = "overlay"
    graphroot = "${graphroot}"
  '';
in

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      # inputs.home-manager.nixosModules.default
      (fetchTarball {
        url = "https://github.com/nix-community/nixos-vscode-server/tarball/master";
        sha256 = "1z4ssjbv39pr28qzcy9k6j9ycvgxxzdvd7xvyvcsblz9hnws745w";
      })
      ./../../modules/sops.nix
      ./../../modules/home-network.nix
      ./../../modules/default-users.nix
      ./../../modules/ssh-access.nix
      ./../../modules/locales.nix
      ./../../modules/podman.nix

      ./../../modules/rootless-podman-compose.nix
      ./../../services/forgejo/forgejo.nix
      ./../../services/blog/blog.nix
      ./../../services/home-assistant/home-assistant.nix
       ./../../services/immich/immich.nix
      ./../../services/mealie/mealie.nix
      ./../../services/minecraft-server/minecraft-server.nix
      ./../../services/matrix/matrix.nix
      ./../../services/nextcloud/nextcloud.nix
       ./../../services/opendiving/opendiving.nix
      ./../../services/pihole/pihole.nix
      ./../../services/traefik/traefik.nix
      ./../../services/vaultwarden/vaultwarden.nix
    ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Network config
  networking.networkmanager.enable = true;
  # Matter commissioning uses the host's hci0 adapter through BlueZ/DBus.
  hardware.bluetooth.enable = true;
  networking.hostName = "NixOs-Master"; # Define your hostname.
  networking.interfaces.eth0.ipv4.addresses = [ {
    address = "192.168.0.180";
    prefixLength = 24;
  } ];

  boot.kernel.sysctl = {
    # Permit rootless Traefik to publish the standard HTTP and HTTPS ports.
    "net.ipv4.ip_unprivileged_port_start" = 80;
  };

  services.rootlessCompose = {
    enable = true;
    serviceRoot = "/home/vale/dotfiles/services";
    requiredMounts = [ "/mnt/disk" "/mnt/ssd" ];
    managedStacks = [
      "traefik"
      "nextcloud"
      "immich"
      "mealie"
      "matrix"
      "blog"
      "forgejo"
      "wallabag"
    ];
  };

  # The rootless service account traverses the checked-in Compose directory
  # under Vale's home, but cannot list Vale's home directory or write the repo.
  users.users.vale.homeMode = "0751";

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    gnumake
    podman
    podman-compose
  ];

  virtualisation.containers.storage.settings = {
    storage = {
      driver = "overlay";
      graphroot = "/mnt/ssd/containers/storage";
      runroot = "/run/containers/storage";
    };
  };
  systemd.services.podman.serviceConfig.RequiresMountsFor = [ "/mnt/ssd" ];

  # List services that you want to enable:
  services.vscode-server.enable = true;

  # Or disable the firewall altogether.
  #networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "24.05"; # Did you read the comment?
}
