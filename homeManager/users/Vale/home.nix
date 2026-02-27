{ config, pkgs, osConfig, ... }:
let
  hostname = osConfig.networking.hostName;
  hostSpecificConfig = import ./hosts/${hostname}.nix;
in
{
  imports = [ 
    ./../../modules/default.nix 
    hostSpecificConfig
  ];

  # Home Manager needs a bit of information about you and the paths it should manage
  home.username ="vale";
  home.homeDirectory = "/home/vale";
  
  # This value determines the Home Manager release that your configuration is compatible with.
  # This helps avoid breakage when a new Home Manager release introduces backwards incompatible changes.
  #
  # You shoud not change this value, even if you update Home Manager. If you do want to update the Value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "24.11"; # Please read comment before changing.
  
  
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Vale";
        email = "valentin.springer99@gmail.com";
      };
      pull.rebase = true;
      rebase = {
        autoStash = true;
      };
    };
  };

  home.packages = with pkgs; [
    coreutils # Core utils in Rust
    zoxide # smarter cd command
    starship # better prompt
    dust
    wallust # Theme Manager? Replace?
    git
    delta # Better Diff
    helix # Editor
    zellij # Terminal Multiplexer
    gitui # Ui for Git
    yazi # File Explorer
    (buildEnv { name = "set_random_wallpaper"; paths = [ ./dotfiles ];})    
  ];

  # Home Manager is pretty good at managing dotfiles. The primary way to manage plain files is through 'home.file'.
  home.file = {
    ".bashrc".source = ./dotfiles/bashrc;
    ".vscode-root/User/settings.json".source = ./dotfiles/vs-code-settings.json;
    ".config/VSCodium/User/settings.json".source = ./dotfiles/vs-code-settings.json;
    ".config/yazi/yazi.toml".source = ./dotfiles/yazi.toml;
    ".config/zellij/".source = ./dotfiles/zellij;
    ".config/helix/".source = ./dotfiles/helix;
    ".config/wallust/".source = ./dotfiles/wallust;
    ".config/starship.toml".source = ./dotfiles/starship.toml;
  };

  home.sessionVariables = {
    EDITOR = "hx";
  };

  # Wallpaper Changer
  # systemd.user.timers."wallpaper" = {
  #   Install.WantedBy = [ "timers.target"];
  #   Unit.Description = "Timer for Changin Wallpaper & Theme every Hour";
  #   Timer = {
  #     OnBootSec = "10min";
  #     OnUnitActivateSec = "30min";
  #     Unit = "wallpaper.service";
  #   };
  # };

  # systemd.user.services."wallpaper" = {
  #   Unit.Description = "Set a Random Wallpaper & Color Scheme";
  #   Service = {
  #     ExecStart = "/home/vale/.nix-profile/bin/set_random_wallpaper.sh";
  #     Type = "oneshot";
  #   };
  #   Install.WantedBY = [ "default.target" ];
  # };
}
