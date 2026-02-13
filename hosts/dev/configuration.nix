# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, lib, inputs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./../../modules/sops.nix
      ./../../modules/locales.nix
      ./../../modules/podman.nix
      #./../../modules/auto-maintainance.nix
    ];

  # secrets
  sops.secrets."my-password" = { };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  networking.hostName = "dev"; # Define your hostname.
  networking.networkmanager.enable = true;

  # Display Manager Config
  # Enable automatic login for the user.
  services.xserver.enable = true;
  services.displayManager.autoLogin.enable = true;
  services.displayManager.autoLogin.user = "vale";
  # services.displayManager.defaultSession = "hyprland";
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    extraPackages = with pkgs; [
      sddm-astronaut
    ];
    theme = "sddm-astronaut-theme";
  };

  services.desktopManager.plasma6.enable = true;

  programs.hyprland = {
    enable = true;
    xwayland.enable = true; # Enable X Applications
  };

  # Optional, hint Electron apps to use Wayland:
  # environment.sessionVariables.NIXOS_OZONE_WL = "1";

  xdg.portal.enable = true;
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # ------------

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    audio.enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.vale = {
    isNormalUser = true;
    description = "Vale";
    extraGroups = [ "networkmanager" "wheel" ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    zellij
    helix
    vscodium
    home-manager
    gnumake
    hyprlock # Lockscreen for Hyperland
    fprintd # fingerprint detector
    alacritty # Terminal required for Hyperland
    waybar # for Hyperland
    dunst # notifcation Daemon
    libnotify # Dependency o Dunst
    wget
    git
    firefox
    moonlight-qt

    nextcloud-client

    sddm-astronaut
    kdePackages.qtmultimedia # Bug with SDDM Packages

    #spotify
    # k3s # Disable because of Port 80 Clash with Traefik
  ];

  
  # Enable UPower daemon
  services.upower.enable = true;

  # Optional: enable power-profiles-daemon if you also want performance modes
  services.power-profiles-daemon.enable = true;

  # (Optional) make sure D-Bus is running for Quickshell to talk to UPower
  services.dbus.enable = true;

  hardware.bluetooth.enable = true;

  # Install all Nerdfonts
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    font-awesome
    material-symbols # Temporary move to Home Manager Config for Quickshell
  ];
  home-manager.backupFileExtension = "backup";

  programs.firefox = {
    enable = true;
    package = pkgs.firefox;
    #profiles."default" = {
    #    isDefault = true;
    #};
  };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "yes";
      PasswordAuthentication = true; # Use Password instead of Keys for now
    };
  };

  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [ 22 5173 ];
  #networking.firewall.allowedUDPPortRanges = [ 
  #  { from = 47998; to = 48000; }
  #  { from = 8000; to = 8010; }	
  #];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?
}
