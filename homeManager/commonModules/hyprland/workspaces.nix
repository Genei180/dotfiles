{ config, username, ...}: let
  # inherit
    # (import ../../../hosts/${host}/variables.nix)
    # extraMonitorSettings
    # ;
in {
  wayland.windowManager.hyprland = {
    settings = {
      # Workspace rules
      workspace = [
        "1, monitor:eDP-1"
        "2, monitor:eDP-1"
        "3, monitor:eDP-1"
        "4, monitor:eDP-1"
        "5, monitor:eDP-1"
        "6, monitor:eDP-1"
        "7, monitor:eDP-1"
        "8, monitor:eDP-1"
        "9, monitor:eDP-1"

        "10, monitor:DP-2"
        "20, monitor:DP-3"
      ];
    };
  };
}

