{ config, pkgs, lib, nixos-raspberrypi, ... }:

{
  sops.secrets.nixos_password_hash.sopsFile = ../../secrets/users.yaml;
  sops.secrets.tvos_root_password_hash.sopsFile = ../../secrets/users.yaml;
  sops.secrets.wifi_psk.sopsFile = ../../secrets/network.yaml;

  imports = with nixos-raspberrypi.nixosModules; [
    raspberry-pi-5.base
    raspberry-pi-5.page-size-16k
    raspberry-pi-5.display-vc4
    ../../modules/sops.nix
  ];

  time.timeZone = "Europe/Berlin";
  networking.hostName = "tvos";

  environment.systemPackages = with pkgs; [
    tree
    vim
    helix
    gnumake
    git

    kdePackages.plasma-bigscreen
    kdePackages.kdeconnect-kde
  ];

  # --- Users ---
  users.users.nixos = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" ];
    hashedPasswordFile = config.sops.secrets.nixos_password_hash.path;
  };

  users.users.root.hashedPasswordFile = config.sops.secrets.tvos_root_password_hash.path;

  security.polkit.enable = true;

  security.sudo = {
    enable = true;
    wheelNeedsPassword = false;
  };

  services.desktopManager.plasma6.enable = true;
  services.displayManager.defaultSession = "plasma-bigscreen";
  services.getty.autologinUser = "nixos";
    # Optional, hint Electron apps to use Wayland:
  # environment.sessionVariables.NIXOS_OZONE_WL = "1";

  xdg.portal.enable = true;
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
  };


  nix.settings.trusted-users = [ "nixos" ];
  nix.settings.substitutes = [ "https://nixos.org" ];

  # --- Networking ---
  networking = {
    useNetworkd = true;
    wireless.enable = true;
    wireless.networks."Pretty-Fly-for-a-Wi-Fi".pskRaw = "ext:${config.sops.secrets.wifi_psk.path}";
  };

  # --- Kernel / Firmware ---
  boot = {
    kernelPackages = pkgs.linuxAndFirmware.v6_6_31.linuxPackages_rpi5;
  };

  nixpkgs.overlays = lib.mkAfter [
    (self: super: {
      inherit (pkgs.linuxAndFirmware.v6_6_31) raspberrypiWirelessFirmware raspberrypifw;
    })
  ];

  system.stateVersion = config.system.nixos.release;
}
