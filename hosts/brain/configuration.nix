

# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./../../modules/sops.nix
      ./../../modules/locales.nix
      ./../../modules/home-network.nix
      # ./../../modules/podman.nix
      ./../../modules/default-users.nix
      ./../../modules/ssh-access.nix
    ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  
  # Network config
  networking.hostName = "Brain"; # Define your hostname.
  networking.interfaces.eth0.ipv4.addresses = [ {
    address = "192.168.0.40";
    prefixLength = 24;
  } ];
  
  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    helix
    wget
    git
    gnumake
    docker
    docker-compose
  ];

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
    settings.PasswordAuthentication = false;
  };

  hardware.nvidia-jetpack.enable = true;
  hardware.nvidia-jetpack.som = "orin-nano"; # Other options include orin-agx, xavier-nx, and xavier-nx-emmc
  hardware.nvidia-jetpack.carrierBoard = "devkit";
  hardware.nvidia-jetpack.super = true;

  # Enable OCI Container Support
  hardware.nvidia-container-toolkit.enable = true;
  # Enable common container config files in /etc/containers
  #virtualisation.podman.enable = true
  virtualisation = {
    docker = {
      enable = true;
    };
  };
  systemd.services.docker.environment = {
    MOBY_DISABLE_PIGZ = "1"; # Needed as else Docker Pull will Fail with "failed to register layer: archive/tar: invalid tar header"
  };

  # Enable GPU support - needed even for CUDA and containers
  hardware.graphics.enable = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.11"; # Did you read the comment?
}
