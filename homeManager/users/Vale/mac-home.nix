{ config, inputs, pkgs, osConfig, ... }:
let
  hostname = osConfig.networking.hostName;
  hostSpecificConfig = import ./hosts/${hostname}.nix;
in
{
  imports = [ 
    ./modules/dev.nix 
  ];

  # Home Manager needs a bit of information about you and the paths it should manage
  home.username ="vale";
  home.homeDirectory = "/Users/vale";

  home.file = {
    ".zshrc".source = ./../dotfiles/zshrc;
    ".config/wallust/".source = ./dotfiles/wallust;
  };

  # This value determines the Home Manager release that your configuration is compatible with.
  # This helps avoid breakage when a new Home Manager release introduces backwards incompatible changes.
  #
  # You shoud not change this value, even if you update Home Manager. If you do want to update the Value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "24.11"; # Please read comment before changing.
}
