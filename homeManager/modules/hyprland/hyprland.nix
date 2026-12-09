{ lib, pkgs, ... }:
{
  home.packages = with pkgs; [
    awww
    brightnessctl
    playerctl
    hyprlock
    fprintd
    alacritty
    waybar
    dunst
    libnotify
  ];

  systemd.user.services.awww = {
    Unit = {
      Description = "awww wallpaper daemon";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session-pre.target" ];
    };

    Service = {
      ExecStart = "${pkgs.awww}/bin/awww-daemon";
      Restart = "on-failure";
      RestartSec = 1;
    };

    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.targets.hyprland-session.Unit.Wants = [
    "xdg-desktop-autostart.target"
  ];

  # The old unmanaged hyprland.conf is Hyprland's tutorial stub. Hyprland
  # 0.57 reads the Home Manager-managed Lua configuration instead.
  home.activation.removeLegacyHyprlangStub = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
    rm -f "$HOME/.config/hypr/hyprland.conf"
  '';

  wayland.windowManager.hyprland = {
    enable = true;
    # Hyprland and xdg-desktop-portal-hyprland are provided once by the
    # NixOS Hyprland module. Home Manager only owns this user's Lua config.
    package = null;
    portalPackage = null;
    configType = "lua";

    systemd = {
      enable = true;
      enableXdgAutostart = true;
    };

    xwayland.enable = true;

    # Feature modules contribute Lua with extraLuaFiles. Keeping this empty
    # avoids Home Manager's newer automatic Lua renderer on Hyprland 0.57.2.
    settings = { };

    extraLuaFiles."00-base" = ''
      hl.config({
        input = {
          kb_layout = "de",
          kb_options = "grp:alt_caps_toggle,caps:super",
          numlock_by_default = true,
          repeat_delay = 300,
          follow_mouse = 1,
          float_switch_override_focus = 0,
          sensitivity = 0,
          touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            scroll_factor = 0.8,
          },
        },
        general = {
          layout = "dwindle",
          gaps_in = 5,
          gaps_out = 5,
          border_size = 2,
          resize_on_border = true,
        },
        binds = { hide_special_on_workspace_change = true },
        misc = {
          layers_hog_keyboard_focus = true,
          initial_workspace_tracking = 2,
          mouse_move_enables_dpms = true,
          key_press_enables_dpms = false,
          disable_hyprland_logo = true,
          disable_splash_rendering = true,
          enable_swallow = false,
          vrr = 0,
          enable_anr_dialog = true,
          anr_missed_pings = 20,
        },
        dwindle = { preserve_split = true, force_split = 2 },
        decoration = {
          rounding = 10,
          blur = { enabled = true, size = 3, passes = 1, ignore_opacity = false, new_optimizations = true },
          shadow = { enabled = true, range = 4, render_power = 3, color = "rgba(1a1a1aee)" },
        },
        animations = { enabled = true },
        ecosystem = { no_donation_nag = true, no_update_news = false },
        cursor = {
          sync_gsettings_theme = true,
          no_hardware_cursors = 2,
          enable_hyprcursor = true,
          warp_on_change_workspace = 2,
          no_warps = true,
        },
        xwayland = { force_zero_scaling = true },
        master = { new_status = "master", new_on_top = 1, mfact = 0.5 },
      })
    '';
  };
}