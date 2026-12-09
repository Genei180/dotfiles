{ ... }: {
  wayland.windowManager.hyprland.extraLuaFiles."20-animations" = ''
    hl.animation({ leaf = "windows", enabled = true, speed = 6, bezier = "default", style = "slide" })
    hl.animation({ leaf = "windowsIn", enabled = true, speed = 6, bezier = "default", style = "slide" })
    hl.animation({ leaf = "windowsOut", enabled = true, speed = 5, bezier = "default", style = "slide" })
    hl.animation({ leaf = "windowsMove", enabled = true, speed = 5, bezier = "default", style = "slide" })
    hl.animation({ leaf = "border", enabled = true, speed = 1, bezier = "linear" })
    hl.animation({ leaf = "fade", enabled = true, speed = 10, bezier = "default" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "default" })
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 5, bezier = "default", style = "slidevert" })
  '';
}


