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
      ./../../modules/plasma-display-manager.nix
      ./../../modules/auto-maintainance.nix
      ./../../modules/ssh-access.nix
    ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "chongus"; # Define your hostname.
  networking.interfaces.eth0.ipv4.addresses = [ {
    address = "192.168.0.182";
    prefixLength = 24;
  } ];
 
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  networking.interfaces.eth0.wakeOnLan.enable = true;

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  services.xserver.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "de";
    variant = "";
  };

  services.xrdp.enable = true;
  services.xrdp.defaultWindowManager = "plasma";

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

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Enable automatic login for the user.
  services.displayManager.autoLogin.enable = true;
  services.displayManager.autoLogin.user = "vale";

  # Install firefox.
  programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Steam service account for dedicated game servers.
  users.users.steam = {
    isNormalUser = true;
    description = "steam";
    packages = with pkgs; [
      steamcmd
      steam-run
    ];
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    xdg-desktop-portal-gtk # Required by Steam
    git
    gnumake
    tmux
    # k3s # Disable because of Port 80 Clash with Traefik
    # Local AI
    rocmPackages.rocm-runtime
    rocmPackages.rocm-smi
    rocmPackages.clr

    # Video editing
    vlc
    losslesscut-bin
    davinci-resolve
    kdePackages.kate
    kdePackages.kdenlive
  ];

  fonts.packages = with pkgs; [
    noto-fonts
    open-sans
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };
  
  programs.steam = {
    enable = true; 
    #remotePlay.openFirewall = true; # Optional: Allows Steam Remote Play
    #dedicatedServer.openFirewall = true; # Optional: Allows game servers
  };

  services.udisks2.enable = true;

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = true; # Use Password instead of Keys for now
    };
  };

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
    settings = {
      sunshine_name = "Chongus Maximus";
      # Auto-detection selects KMS capture on this dual-AMD-GPU Plasma Wayland
      # session. That path sends cursor-only/black frames to Moonlight, while
      # Sunshine already detects KDE's working XDG Portal stream for HDMI-A-1.
      capture = "portal";
      # The RADV Vulkan encoder initializes but produces black H.264 and HEVC
      # streams. VA-API on the same RX 7900 XTX has been verified with a
      # software-decoded H.264 Moonlight session from Top.
      encoder = "vaapi";
    };
    applications = {
      env= {
        PATH= "$(PATH):$(HOME)/.local/bin";
      };
      apps= [
        {
          name= "Desktop";
          image-path= "desktop.png";
        }
        {
          name= "Steam Big Picture";
          image-path= "steam.png";
          output= "~\/SteamBigPicture.log";
          detached= [
            # Sunshine already runs in Vale's graphical user manager. Running
            # this through sudo drops the session D-Bus/Wayland environment,
            # leaving Moonlight at "Starting Stream Big Picture".
            "setsid steam steam://open/bigpicture"
          ];
        }
      ];
    };
  };

  # Keep the server-side pairing certificate database encrypted in Git. The
  # state file itself stays writable for Sunshine: it is restored only after a
  # missing-file recovery, never replaced on a normal rebuild. Refresh the
  # encrypted snapshot after intentionally pairing or revoking a client.
  sops.secrets.sunshine_pairing_state = {
    sopsFile = ../../secrets/streaming/pairings.yaml;
    key = "sunshine_state_json";
    owner = "vale";
    group = "users";
    mode = "0600";
  };

  system.activationScripts.restoreSunshinePairingState = {
    deps = [ "setupSecrets" ];
    text = ''
      sunshine_state=/home/vale/.config/sunshine/sunshine_state.json
      if [ ! -e "$sunshine_state" ]; then
        install -d -m 0700 -o vale -g users /home/vale/.config/sunshine
        install -m 0600 -o vale -g users \
          ${config.sops.secrets.sunshine_pairing_state.path} "$sunshine_state"
      fi
    '';
  };

  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [ 3000 11434 47984 47989 47990 48010 ];
  networking.firewall.allowedUDPPortRanges = [ 
    { from = 2302; to = 2306; }
    { from = 47998; to = 48000; }
    { from = 8000; to = 8010; }	
  ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?
}
