# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./../../modules/sops.nix
      ./../../modules/default-users.nix
      ./../../modules/home-network.nix
      ./../../modules/locales.nix
      ./../../modules/podman.nix
      ./../../modules/podman-compose.nix
      # Automatic upgrades can interrupt long-running media encodes.
      ./../../modules/ssh-access.nix
      ./../../services/media-ripper/media-ripper.nix
    ];

  # Bootloader.
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda";
  boot.loader.grub.useOSProber = true;


  networking.hostName = "ripper"; # Define your hostname.
  networking.interfaces.eth0.ipv4.addresses = [ {
    address = "192.168.0.183";
    prefixLength = 24;
  } ];
  # Enable networking
  networking.networkmanager.enable = true;

  # Recovery fallback while SOPS-managed key-based SSH is verified on this
  # host. Remove this override after logging in successfully with the key.
  services.openssh.settings.PasswordAuthentication = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Headless media appliance: no local graphical session, XRDP, or streaming
  # desktop is required for Jellyfin/ARM.
  systemd.defaultUnit = "multi-user.target";

  # Keep the server available for disc ripping and remote access. Wake-on-LAN
  # is enabled on the physical Ethernet NIC and can wake the machine from a
  # supported powered-off/sleep state using eth0's MAC address.
  networking.interfaces.eth0.wakeOnLan.enable = true;
  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
  };
  services.logind.settings.Login = {
    IdleAction = "ignore";
    HandlePowerKey = "ignore";
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # MakeMKV needs the SCSI generic interface in addition to /dev/sr0 to
  # interrogate and decrypt optical discs. The sg module creates /dev/sg*.
  boot.kernelModules = [ "sg" ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    ethtool
    makemkv
    handbrake
    libdvdcss
    udiskie
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };
  
  # Temporary library location on the existing system disk. Move this to a
  # separately mounted media HDD when one is installed.
  services.mediaRipper = {
    enable = true;
    mediaRoot = "/var/lib/media-ripper";
    opticalDrive = "/dev/sr0";
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?
}
