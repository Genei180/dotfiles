# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/sops.nix
    ../../modules/locales.nix
    ../../modules/home-network.nix
    ../../modules/default-users.nix
    ../../modules/ssh-access.nix
  ];

  networking.hostName = "Brain";
  networking.interfaces.eth0.ipv4.addresses = [
    {
      address = "192.168.0.40";
      prefixLength = 24;
    }
  ];

  hardware.nvidia-jetpack.enable = true;
  hardware.nvidia-jetpack.som = "orin-nano";
  hardware.nvidia-jetpack.carrierBoard = "devkit";
  hardware.nvidia-jetpack.super = true;

  environment.systemPackages = with pkgs; [
    docker
    docker-compose
  ];

  hardware.nvidia-container-toolkit.enable = true;
  hardware.graphics.enable = true;

  virtualisation.docker.enable = true;
  # Ollama runs in a Jetson CUDA container through the NVIDIA Container Toolkit.  # Keep Docker enabled here; the obsolete Docker enableNvidia option is not used.

  # Jetson Docker image extraction can fail with "archive/tar: invalid tar
  # header" unless pigz is disabled in the daemon environment.
  systemd.services.docker.environment.MOBY_DISABLE_PIGZ = "1";

  networking.firewall.allowedTCPPorts = [ 10200 ]; # Piper

  # Preserve the release used when this machine was first installed.
  system.stateVersion = "25.11";
}
