{ ... }: {
  wayland.windowManager.hyprland.extraLuaFiles."50-windowrules" = ''
    local function rule(name, match, properties)
      properties.name = name
      properties.match = match
      hl.window_rule(properties)
    end

    -- Rules are evaluated when a client maps. Keep tag-dependent behavior in
    -- the same rule as the tag assignment; matching a tag in a later rule is
    -- not re-evaluated after the first rule adds that tag.
    rule("codium", { class = "^(codium)$" }, { tag = "+projects", opacity = "0.90 0.80" })
    rule("firefox", { class = "^(firefox)$" }, { tag = "+browser", opacity = "0.90 0.80" })
    rule("alacritty", { class = "^(Alacritty)$" }, { tag = "+terminal", opacity = "0.80 0.70" })
    rule("tag-steam", { class = "^(steam)$" }, { tag = "+gamestore" })
    rule("games", { class = "^(steam_app_\\d+)$" }, { tag = "+games", no_blur = true, fullscreen = true })
    rule("tag-rofi", { class = "^(Rofi)$" }, { tag = "+launcher", float = true })
    rule("obsidian", { class = "^(md\\.obsidian\\.Obsidian)$" }, { tag = "+notes", opacity = "0.92 0.84" })
    rule("spotify", { class = "^(spotify)$" }, { tag = "+media", opacity = "0.92 0.84" })
    rule("pip", { title = "^(Picture-in-Picture)$" }, { float = true, pin = true, keep_aspect_ratio = true, move = "72% 7%", opacity = "0.95 0.75" })
    rule("codium-modal", { class = "^(codium)$", modal = true }, { float = true, center = true })
    rule("add-folder", { initial_title = "^(Add Folder to Workspace)$" }, { float = true, size = "70% 60%" })
    rule("open-files", { initial_title = "^(Open Files)$" }, { float = true, size = "70% 60%" })
    rule("save-dialog", { initial_title = "^(wants to save)$" }, { float = true })
  '';
}
