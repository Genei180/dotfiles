# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, lib, inputs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./../../modules/sops.nix
      ./../../modules/default-users.nix
      ./../../modules/locales.nix
      ./../../modules/podman.nix
      ./../../modules/display-manager.nix
      #./../../modules/auto-maintainance.nix
    ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  networking.hostName = "dev"; # Define your hostname.
  networking.networkmanager.enable = true;
  # Fix Network not starting (See https://github.com/NixOS/nixpkgs/issues/227591)
  networking.interfaces.wlo1.useDHCP = true;
  networking.wireless.interfaces = ["wlo1"];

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

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true; # for Rustdesk

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    firefox

    wireguard-tools
    
    android-tools
    android-studio
    jdk21

    libreoffice

    obsidian
    spotify

    displaylink
  ];

  # For Display Link
  # Ensure EVDI kernel modules load (usually triggered automatically by the videoDriver, but helpful for stability)
  boot.extraModulePackages = [ config.boot.kernelPackages.evdi ];
  boot.kernelModules = [ "evdi" ];

  # Ensure the DisplayLink Manager daemon runs in the background
  systemd.services.dlm = {
    description = "DisplayLink Manager Service";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udevd.service" ];
    serviceConfig = {
      ExecStart = "${pkgs.displaylink}/bin/DisplayLinkManager";
      Restart = "always";
    };
  };
  
  # Secret Provider (for Nextcloud)
  services.gnome.gnome-keyring.enable = true;

  # Enable UPower daemon
  services.upower.enable = true;
  # Optional: enable power-profiles-daemon if you also want performance modes
  services.power-profiles-daemon.enable = true;
  # (Optional) make sure D-Bus is running for Quickshell to talk to UPower
  services.dbus.enable = true;

  hardware.bluetooth.enable = true;

  # For Tauri Deploying to Android (Android aapt2)
  programs.nix-ld.enable = true;

  # Install all Nerdfonts
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    font-awesome
    material-symbols # Temporary move to Home Manager Config for Quickshell
  ];
  
  programs.firefox = {
    enable = true;
    package = pkgs.firefox;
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
  networking.firewall.allowedTCPPorts = [ 
    22
    5173 # Svelte Development Site 
  ];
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
