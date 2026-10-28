{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    hyprsunset
  ];

  # Keep exactly one long-running instance. The Home Assistant PC controller
  # changes its filter at runtime through `hyprctl hyprsunset`.
  services.hyprsunset = {
    enable = true;
    package = pkgs.hyprsunset;
  };
}
