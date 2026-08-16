{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    rofi
    iosevka
    nerd-fonts.iosevka
  ];

  # programs.rofi = {
  #   enable = true;
  #   # package = pkgs.rofi;

  #   # theme = "gruvbox-dark";

  #   # extraConfig = {
  #   #   modi = "drun,run,window";
  #   #   show-icons = true;
  #   #   display-drun = "Apps";
  #   #   display-run = "Run";
  #   #   display-window = "Windows";
  #   # };
  # };
}
