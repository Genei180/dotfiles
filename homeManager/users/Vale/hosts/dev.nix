{
  config,
  pkgs,
  ...
}: let
in {

    imports = [ 
      ./../modules/ui.nix
      ./../modules/shell.nix
    ];

    home.packages = with pkgs; [
      rustdesk
    ];

    set_wallpaper = {
      allowedTags = "sfw";
    };

    # Host-specific monitor configuration.
    wayland.windowManager.hyprland.extraLuaFiles."60-host" = ''
      hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1.3 })
      hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto-center-up", scale = 1 })
    '';

    systemd.user.services.hyprland-host-autostart = {
      Unit = {
        Description = "Start dev desktop applications in Hyprland";
        PartOf = [ "hyprland-session.target" ];
      };

      Service = {
        Type = "oneshot";
        ExecStart = pkgs.writeShellScript "hyprland-dev-autostart" ''
          ${pkgs.hyprland}/bin/hyprctl dispatch exec '[workspace 1 silent] alacritty'
          ${pkgs.hyprland}/bin/hyprctl dispatch exec '[workspace 2 silent] firefox --new-instance -P "Vale"'
          ${pkgs.hyprland}/bin/hyprctl dispatch exec '[workspace 2 silent] firefox --new-instance -P "Work"'
          ${pkgs.hyprland}/bin/hyprctl dispatch exec '[workspace 3 silent] codium --new-window ~/Nextcloud/SeiltechnikUlm/KONTUR/KONTUR/'
          ${pkgs.hyprland}/bin/hyprctl dispatch exec '[workspace 10 silent] codium --new-window ~/dotfiles'
          ${pkgs.hyprland}/bin/hyprctl dispatch exec '[workspace special silent] obsidian'
        '';
      };

      Install.WantedBy = [ "hyprland-session.target" ];
    };
}
