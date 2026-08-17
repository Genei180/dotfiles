{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    grim
    slurp
    wl-clipboard
  ];

  wayland.windowManager.hyprland.settings = {
    bind = [
      ''Super, Print, exec, grim -g "$(slurp -d)" - | wl-copy''
    ];
  };

}
