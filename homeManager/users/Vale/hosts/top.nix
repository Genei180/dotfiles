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

    set_wallpaper = {
      allowedTags = "sfw";
      nsfwTags = "sketchy";
      safeWifiSsids = [ osConfig.home.network ];
    };

    # Host monitor layout and startup applications. Hyprland 0.57 uses Lua
    # for runtime dispatch, so starting applications via
    # hl.exec_cmd keeps each command and its workspace selector structured,
    # rather than passing legacy hyprlang syntax through `hyprctl dispatch`.
    wayland.windowManager.hyprland.extraLuaFiles."60-host" = ''
      hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1 })
      hl.monitor({ output = "DP-2", mode = "preferred", position = "auto-left", scale = 1 })
      hl.monitor({ output = "DP-3", mode = "preferred", position = "auto-right", scale = 1 })

      hl.on("hyprland.start", function()
        hl.exec_cmd("alacritty", { workspace = "1 silent" })
        hl.exec_cmd("firefox --new-instance -P Vale", { workspace = "2 silent" })
        hl.exec_cmd("spotify", { workspace = "4 silent" })
        hl.exec_cmd("codium --new-window ~/dotfiles", { workspace = "10 silent" })
        hl.exec_cmd("obsidian", { workspace = "special silent" })
      end)
    '';

}
