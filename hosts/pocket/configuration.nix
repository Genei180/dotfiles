{ pkgs, ... }:

{
  imports = [
    ../../modules/sops.nix
    ../../modules/default-users.nix
    ../../modules/home-network.nix
    ../../modules/locales.nix
    ../../modules/printers.nix
    ../../modules/podman.nix
    ../../modules/ssh-access.nix
  ];

  networking.hostName = "pocket";
  networking.networkmanager.enable = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.allowUnfree = true;

  # Mobile NixOS's non-modular kernel has no module tree. Newer Nixpkgs
  # creates an empty tree, which its aggregator otherwise passes to depmod as ".".
  nixpkgs.overlays = [
    (final: prev: {
      aggregateModules = modules:
        prev.lib.makeOverridable ({ name ? "kernel-modules" }:
          ((prev.aggregateModules modules).override { inherit name; }).overrideAttrs (old: {
            postBuild = prev.lib.replaceStrings
              [ ''if ! test -d "$out/lib/modules"; then'' ]
              [ ''if ! test -d "$out/lib/modules" || ! compgen -G "$out/lib/modules/*" > /dev/null; then'' ]
              old.postBuild;
          })) {};
    })
  ];

  # Preserve the original bootstrap workaround for cross-compilation issues.
  mobile.boot.boot-control.enable = false;

  # GNOME configuration retained for reverting the Plasma Mobile test.
  # services.xserver.enable = true;
  # services.desktopManager.gnome.enable = true;
  # services.displayManager.gdm.enable = true;

  # environment.gnome.excludePackages = with pkgs; cl[
  #   baobab cheese eog epiphany simple-scan totem yelp evince file-roller
  #   geary seahorse gnome-calculator gnome-calendar gnome-characters gnome-clocks
  #   gnome-contacts gnome-font-viewer gnome-logs gnome-maps gnome-music
  #   gnome-screenshot gnome-system-monitor gnome-weather gnome-disk-utility
  #   gnome-connections
  # ];

  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = true;
  # KWin must start an input method for the Wayland login screen.
  services.displayManager.sddm.wayland.compositorCommand =
    "${pkgs.kdePackages.kwin}/bin/kwin_wayland --no-global-shortcuts --no-kactivities --no-lockscreen --locale1 --inputmethod ${pkgs.kdePackages.plasma-keyboard}/bin/plasma-keyboard";
  services.displayManager.sessionPackages = [ pkgs.kdePackages.plasma-mobile ];
  services.displayManager.defaultSession = "plasma-mobile";
  services.gnome.gnome-keyring.enable = true;
  programs.dconf.enable = true;
  programs.system-config-printer.enable = true;

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  hardware.bluetooth.enable = true;

  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    font-awesome
    material-symbols
  ];

  environment.systemPackages = with pkgs; [
    kdePackages.plasma-mobile
    alacritty
    fastfetch
    git
    vim
    firefox
  ];

  # Retain the state version of the original installation.
  system.stateVersion = "25.11";
}
