{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    hyprsunset
  ];

  wayland.windowManager.hyprland.settings.exec-once = [ "hyprsunset --temperature 3500" ];

  services.hyprsunset = {
    enable = true;
    package = pkgs.hyprsunset;
    transitions = {
      sunrise = {
        calendar = "*-*-* 05:00:00";
        requests = [
          [ "temperature" "6500" ]
          # [ "gamma 100" ]
        ];
      };
      sunset = {
        calendar = "*-*-* 20:00:00";
        requests = [
          [ "temperature" "3000" ]
          # [ "gamma 50" ]
        ];
      };
    };
  };
}
