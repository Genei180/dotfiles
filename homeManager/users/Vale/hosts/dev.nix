{
  config,
  pkgs,
  ...
}: let
in {

    wayland.windowManager.hyprland = {
      settings = {
        exec-once = [
          "[workspace 1 silent] alacritty"
          "[workspace 2 silent] codium --new-window ~/Nextcloud/SeiltechnikUlm/KONTUR\\ -\\ Kontroll-\\ und\\ Turnusprüfungs\\ Tool/KONTUR/"
          "[workspace 2 silent] codium --new-window ~/dotfiles"
          "[workspace 3 silent] firefox --new-instance -P \"Vale\""
          "[workspace 3 silent] firefox --new-instance -P \"Work\""
          "[workspace special silent] obsidian"
        ];

        monitor = [
          # Main Monitor
          "eDP-1, preferred, 0x0, 1.3"

          # Rightmost monitor (DP‑3) — place to the top of main
          "HDMI-A-1, preferred, auto-center-up, 1"
        ];
      };
    };
}
