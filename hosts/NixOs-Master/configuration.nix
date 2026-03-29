
# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      # inputs.home-manager.nixosModules.default
      (fetchTarball {
        url = "https://github.com/nix-community/nixos-vscode-server/tarball/master";
        sha256 = "0xjal4zcbmdjdaspfkjbpx1680q7390wfzmj7iad04kp3pc9syf8";
      })

      ./../../modules/home-network.nix
      ./../../modules/default-users.nix
      ./../../modules/locales.nix
      ./../../modules/podman.nix
      ./../../modules/autostart-container-services.nix
    ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  #hardware.bluetooth.enable = false;
  networking.networkmanager.enable = true;

  # Network config
  networking.hostName = "NixOs-Master"; # Define your hostname.
  networking.interfaces.eth0.ipv4.addresses = [ {
    address = "192.168.0.180";
    prefixLength = 24;
  } ];
  
  # Syncthing Setup
  users.users.syncthing = {
    # existing user config
    extraGroups = [ "www-data" ];
  };

  services.syncthing = {
    user = "syncthing";
    enable = true;
    openDefaultPorts = true;
    guiAddress = "0.0.0.0:8384";
    # Optional: GUI credentials (can be set in the browser instead)
    settings = {
      gui = {
        enable = true;
        user = "syncthing";
        password = "0815";
      };
      
      devices = {
        "Supernote" = {
          # Device ID
          id = "N524QTX-F6PVDDT-240P6VY-JACCXNM-G5GZ0W3-ICEGUCF-XS2KIKP-JIIJ3AB";
        };
      };

      # Define the Shared Folders
      folders = {
        "Supernotes Notes" = { # This is the folder Label (can be anything)
          # This is the unique Folder ID, MUST be the same on BOTH devices!
          id = "kzuio-ioywm"; 
        
          # Local path to the folder
          path = "/mnt/raid-drive/nextcloud/html/data/Vale/files/Documents/Obsidian\\ Vault/Supernotes/Notes"; 

          # 3. Link the Folder and Device
          devices = [ "Supernote" ];
          ignorePerms = true;
        };

        "Supernote Inbox" = { # This is the folder Label (can be anything)
          # This is the unique Folder ID, MUST be the same on BOTH devices!
          id = "sbvkv-hxlvm";

          # Local path to the folder
          path = "/mnt/raid-drive/nextcloud/html/data/Vale/files/Documents/Obsidian\\ Vault/Supernotes/Inbox";

          # 3. Link the Folder and Device
          devices = [ "Supernote" ];
          ignorePerms = true;
        };
      };
    };
  };

  networking.firewall.allowedTCPPorts = [
    25565 # Minecraft Server
    6443 # k3s Api Server
    10250 # kublet Metrics
    8384 # Syncthing
  ];

  networking.firewall.allowedUDPPorts = [
    8472 # k3s, flannel: required if usning multi-node for inter-node networking 
  ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    helix
    wget
    git
    gnumake
    # k3s # Disable because of Port 80 Clash with Traefik
    podman
    podman-compose
    mdadm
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

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
    settings.PasswordAuthentication = false;
  };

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
