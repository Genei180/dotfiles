{ config, inputs, pkgs, osConfig, ... }:
let
  hostname = osConfig.networking.hostName;
  hostSpecificConfig = import ./hosts/${hostname}.nix;
in
{
  imports = [ 
    inputs.sops-nix.homeManagerModules.sops
    hostSpecificConfig
    ./../../modules/default.nix 
    ./modules/shell-dev-env.nix 
  ];

  # Home Manager needs a bit of information about you and the paths it should manage
  home.username ="vale";
  home.homeDirectory = "/home/vale";

  sops = {
    age.sshKeyPaths = [ "/etc/ssh/SOPS_SSH_SECRET" ];
    defaultSopsFile = ./../../../secrets/secrets.yaml;

    secrets.wallhaven_api_key = {  };
  };

  # Rofi Config
  home.file = {
    ".config/rofi/config.rasi".source = ./dotfiles/rofi/config.rasi;
  };

  # Theming Config
  home.packages = with pkgs; [
    wallust # Theme Manager? Replace?
  ];
  home.file = {
    ".config/wallust/".source = ./dotfiles/wallust;
  };


  wallhavenSync = {
    enable = true;
    apiKey = "$(cat ${config.sops.secrets.wallhaven_api_key.path})";
    dest = "$HOME/Nextcloud/ValesCloud/Wallpapers/";
    username = "Genei180";
  };

  set_wallpaper = {
    enable = true;
    wallpaperDir = "${config.home.homeDirectory}/Nextcloud/ValesCloud/Wallpapers/";
  };

  systemd.user.services = {
    wallpaper-timer = {
      Unit = {
        Description = "Set a random wallpaper";
        WantedBy = [ "default.target" ];
      };

      Service = {
        Type = "oneshot";
        # TODO: Hardcoded PATH!
        ExecStart = "/etc/profiles/per-user/vale/bin/set_wallpaper";
        StandardOutput = "journal";
        StandardError = "journal";
      };
    };
  };

  systemd.user.timers = {
    wallpaper-timer = {
      Unit = {
        Description = "Timer to periodically change wallpaper";
      };

      Timer = {
        Unit = "wallpaper-timer.service";
        OnCalendar = "*-*-* *:00/30:00";
        Persistent = true;
      };

      Install = {
        WantedBy = [ "timers.target" ];
      };
    };
  };

  # This value determines the Home Manager release that your configuration is compatible with.
  # This helps avoid breakage when a new Home Manager release introduces backwards incompatible changes.
  #
  # You shoud not change this value, even if you update Home Manager. If you do want to update the Value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "24.11"; # Please read comment before changing.
  
}
