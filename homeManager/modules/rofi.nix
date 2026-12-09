{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    rofi
    iosevka
    nerd-fonts.iosevka
  ];

  wayland.windowManager.hyprland.extraLuaFiles."46-rofi" = ''
    hl.bind("SUPER + code:51", hl.dsp.exec_cmd("rofi -show drun"))
  '';

}
