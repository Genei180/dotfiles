{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    rofi
    iosevka
    nerd-fonts.iosevka
  ];

  wayland.windowManager.hyprland.settings = {
    bind = [
      "Super,code:51,exec,rofi -show drun"
    ];
  };
}
