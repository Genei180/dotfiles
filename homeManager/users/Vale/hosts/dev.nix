{
  config,
  pkgs,
  ...
}: let
in {

    imports = [ 
      ./../modules/ui-dev-env.nix 
      ./../modules/shell-dev-env.nix 
    ];

    wayland.windowManager.hyprland = {
      settings = {
        exec-once = [
          "[workspace 1 silent] alacritty"
          "[workspace 2 silent] firefox --new-instance -P \"Vale\""
          "[workspace 2 silent] firefox --new-instance -P \"Work\""
          "[workspace 3 silent] && codium --new-window ~/Nextcloud/SeiltechnikUlm/KONTUR/KONTUR/"
          "[workspace 10 silent] codium --new-window ~/dotfiles"
          "[workspace special silent] obsidian"
        ];

        monitor = [
          # Main Monitor
          "eDP-1, preferred, 0x0, 1.3"

          # Curved Work Monitor
          "HDMI-A-1, preferred, auto-center-up, 1"

          # Mirror to Präsentation Monitor
          #"HDMI-A-1, preferred, auto, 1, mirror, eDP-1"
        ];
      };
    };

    home.packages = with pkgs; [
      rustdesk
    ];

    set_wallpaper = {
      allowedTags = "sfw";
    };
}
