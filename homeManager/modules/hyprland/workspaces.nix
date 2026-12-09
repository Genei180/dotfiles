{ ... }: {
  wayland.windowManager.hyprland.extraLuaFiles."30-workspaces" = ''
    for i = 1, 10 do
      hl.workspace_rule({ workspace = tostring(i), persistent = true, monitor = "eDP-1" })
    end
    hl.workspace_rule({ workspace = "20", persistent = true, monitor = "HDMI-A-1" })
    hl.workspace_rule({ workspace = "30", monitor = "DP-2" })
  '';
}
