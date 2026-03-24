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
          "[workspace 2 silent] firefox --new-instance -P \"Vale\""
          "[workspace 2 silent] firefox --new-instance -P \"Work\""
          "[workspace 3 silent] codium --new-window ~/Nextcloud/SeiltechnikUlm/KONTUR\\ -\\ Kontroll-\\ und\\ Turnusprüfungs\\ Tool/KONTUR/"
          "[workspace 3 silent] codium --new-window ~/dotfiles"
          "[workspace special silent] obsidian"
        ];

        monitor = [
          # Main Monitor
          "eDP-1, preferred, 0x0, 1.3"

          # Curved Work Monitor
          "HDMI-A-1, preferred, auto-center-up, 1"

          # Präsentation Monitor
          #" , preferred, auto, 1, mirror, eDP-1"
        ];
      };
    };

    set_wallpaper = {
      allowedTags = "sfw";
    };
}
