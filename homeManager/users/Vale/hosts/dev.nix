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

    # Host-specific monitor configuration and startup applications.
    wayland.windowManager.hyprland.extraLuaFiles."60-host" = ''
      hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1.3 })
      hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "auto-center-up", scale = 1 })

      hl.on("hyprland.start", function()
        -- VSCodium reuses a single process, so the second window may not
        -- inherit its launcher's workspace. Match the project once its title
        -- is available and stop watching after startup.
        local pending = { KONTUR = "3", dotfiles = "10" }
        local title_subscription
        local timeout
        local function place_codium(window)
          if not window or window.class ~= "codium" then return end
          for project, workspace in pairs(pending) do
            if window.title:find(" - " .. project .. " - VSCodium", 1, true) then
              hl.dispatch(hl.dsp.window.move({ workspace = workspace, window = "address:" .. window.address, silent = true }))
              pending[project] = nil
              break
            end
          end
          if not next(pending) then
            title_subscription:remove()
            timeout:set_enabled(false)
          end
        end
        title_subscription = hl.on("window.title", place_codium)
        timeout = hl.timer(function() title_subscription:remove() end, { timeout = 60000, type = "oneshot" })

        hl.exec_cmd("alacritty", { workspace = "1 silent" })
        hl.exec_cmd("firefox --new-instance -P Vale", { workspace = "2 silent" })
        hl.exec_cmd("firefox --new-instance -P Work", { workspace = "2 silent" })
        hl.exec_cmd("codium --new-window ~/Nextcloud/SeiltechnikUlm/KONTUR/KONTUR/", { workspace = "3 silent" })
        hl.exec_cmd("codium --new-window ~/dotfiles", { workspace = "10 silent" })
        hl.exec_cmd("obsidian", { workspace = "special silent" })
      end)
    '';
}
