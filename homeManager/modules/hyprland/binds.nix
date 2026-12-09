{ ... }: {
  wayland.windowManager.hyprland.extraLuaFiles."40-binds" = ''
    local mainMod = "SUPER"
    local function bind(key, dispatcher, options)
      hl.bind(key, dispatcher, options)
    end
    local function cmd(command)
      return hl.dsp.exec_cmd(command)
    end

    bind(mainMod .. " + Q", cmd("alacritty"))
    bind(mainMod .. " + RETURN", cmd("set_wallpaper"))
    bind(mainMod .. " + W", cmd("firefox"))
    bind(mainMod .. " + E", cmd("dolphin"))
    bind(mainMod .. " + D", cmd("codium"))
    bind(mainMod .. " + L", cmd("hyprlock"))
    bind(mainMod .. " + SPACE", hl.dsp.workspace.toggle_special())
    bind(mainMod .. " + C", hl.dsp.window.close())
    bind(mainMod .. " + F", hl.dsp.window.fullscreen())
    bind(mainMod .. " + SHIFT + I", hl.dsp.layout("togglesplit"))
    bind(mainMod .. " + SHIFT + F", hl.dsp.window.float({ action = "toggle" }))
    bind(mainMod .. " + SHIFT + C", hl.dsp.exit())

    for _, direction in ipairs({ "left", "right", "up", "down", "h", "l", "k", "j" }) do
      local mapped = ({ left = "left", right = "right", up = "up", down = "down", h = "left", l = "right", k = "up", j = "down" })[direction]
      bind(mainMod .. " + " .. direction, hl.dsp.focus({ direction = mapped }))
      bind(mainMod .. " + SHIFT + " .. direction, hl.dsp.window.move({ direction = mapped }))
    end

    bind(mainMod .. " + ALT + F", hl.dsp.exec_raw("workspaceopt allfloat"))
    for _, direction in ipairs({ "left", "right", "up", "down" }) do
      bind(mainMod .. " + ALT + " .. direction, hl.dsp.exec_raw("swapwindow " .. direction))
    end

    for i = 1, 10 do
      local key = tostring(i % 10)
      bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
      bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
    end
    bind(mainMod .. " + SHIFT + SPACE", hl.dsp.window.move({ workspace = "special" }))
    bind(mainMod .. " + CONTROL + right", hl.dsp.focus({ workspace = "e+1" }))
    bind(mainMod .. " + CONTROL + left", hl.dsp.focus({ workspace = "e-1" }))
    bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
    bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
    bind("ALT + TAB", hl.dsp.exec_raw("cyclenext"))
    bind("ALT + SHIFT + TAB", hl.dsp.exec_raw("bringactivetotop"))

    bind("XF86AudioRaiseVolume", cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
    bind("XF86AudioLowerVolume", cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
    bind("XF86AudioMute", cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
    bind("XF86AudioPlay", cmd("playerctl play-pause"), { locked = true })
    bind("XF86AudioPause", cmd("playerctl play-pause"), { locked = true })
    bind("XF86AudioNext", cmd("playerctl next"), { locked = true })
    bind("XF86AudioPrev", cmd("playerctl previous"), { locked = true })
    bind("XF86MonBrightnessDown", cmd("brightnessctl set 5%-"), { locked = true, repeating = true })
    bind("XF86MonBrightnessUp", cmd("brightnessctl set +5%"), { locked = true, repeating = true })
    bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
    bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
  '';
}
