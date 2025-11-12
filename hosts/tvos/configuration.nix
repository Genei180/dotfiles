{ config, pkgs, lib, nixos-raspberrypi, ... }:

{
  imports = with nixos-raspberrypi.nixosModules; [
    raspberry-pi-5.base
    raspberry-pi-5.page-size-16k
    raspberry-pi-5.display-vc4
  ];

  time.timeZone = "Europe/Berlin";
  networking.hostName = "tvos";

  environment.systemPackages = with pkgs; [
    tree
    vim
    helix
    gnumake
    git
  ];

  # --- Users ---
  users.users.nixos = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" ];
    initialHashedPassword = "0815";
  };

  users.users.root.initialHashedPassword = "0815";

  security.polkit.enable = true;

  security.sudo = {
    enable = true;
    wheelNeedsPassword = false;
  };

  services.getty.autologinUser = "nixos";

  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
  };

  nix.settings.trusted-users = [ "nixos" ];

  # --- Networking ---
  networking = {
    useNetworkd = true;
    wireless.enable = true;
    wireless.networks."Pretty-Fly-for-a-Wi-Fi".psk = "***REMOVED***";
  };

  # --- Kernel / Firmware ---
  boot = {
    loader.raspberryPi.bootloader = "kernel";
    loader.raspberryPi.firmwarePackage = pkgs.linuxAndFirmware.v6_6_31.raspberrypifw;
    kernelPackages = pkgs.linuxAndFirmware.v6_6_31.linuxPackages_rpi5;
  };

  nixpkgs.overlays = lib.mkAfter [
    (self: super: {
      inherit (pkgs.linuxAndFirmware.v6_6_31) raspberrypiWirelessFirmware raspberrypifw;
    })
  ];

  system.stateVersion = config.system.nixos.release;
}
