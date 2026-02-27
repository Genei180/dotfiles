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
        "1, persistent, monitor:eDP-1"
        "2, persistent, monitor:eDP-1"
        "3, persistent, monitor:eDP-1"
        "4, persistent, monitor:eDP-1"
        "5, persistent, monitor:eDP-1"
        "6, persistent, monitor:eDP-1"
        "7, persistent, monitor:eDP-1"
        "8, persistent, monitor:eDP-1"
        "9, persistent, monitor:eDP-1"
        "10, persistent, monitor:eDP-1"

        "20, persistent, monitor:HDMI-A-1"
        "30, monitor:DP-2"
      ];
    };
  };
}
