{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    grim
    slurp
    wl-clipboard
  ];

  wayland.windowManager.hyprland.extraLuaFiles."45-screenshot" = ''
    hl.bind("SUPER + PRINT", hl.dsp.exec_cmd("grim -g '$(slurp -d)' - | wl-copy"))
  '';

}
