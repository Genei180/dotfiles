{
  config,
  osConfig,
  pkgs,
  ...
}: let
in {
    imports = [
      ./../modules/ui.nix
      ./../modules/shell.nix
      ./../../../modules/home-assistant-pc-control.nix
    ];

    wayland.windowManager.hyprland = {
      settings = {
        exec-once = [
          "[workspace 1 silent] alacritty"
          "[workspace 2 silent] firefox --new-instance -P \"Vale\""
          "[workspace 4 silent] spotify"
          "[workspace 10 silent] codium --new-window ~/dotfiles"
          "[workspace special silent] obsidian"
        ];

        monitor = [
          # Main Monitor
          "eDP-1, preferred, 0x0, 1"

          # Left monitor (DP‑2) — place to the left of main
          "DP-2, preferred, auto-left, 1"

          # Rightmost monitor (DP‑3) — place to the right of main
          "DP-3, preferred, auto-right, 1"
        ];
      };
    };

    set_wallpaper = {
      allowedTags = "sfw";
      nsfwTags = "sketchy";
      safeWifiSsids = [ osConfig.home.network ];
    };

}
