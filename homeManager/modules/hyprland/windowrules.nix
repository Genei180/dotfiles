{ config, username, ...}: let
  # inherit
    # (import ../../../hosts/${host}/variables.nix)
    # extraMonitorSettings
    # ;
in {
  wayland.windowManager.hyprland = {
    settings = {
      windowrule = [
        # ─────────────────────────────────────────────
        # Tags
        # ─────────────────────────────────────────────

        "match:class ^(codium)$, tag +projects"
        "match:class ^(firefox)$, tag +browser"
        "match:class ^(Alacritty)$, tag +terminal"
        "match:class ^(steam)$, tag +gamestore"
        "match:class ^(steam_app_\\d+)$, tag +games"
        "match:class ^(Rofi)$, tag +launcher"
        "match:class ^(md\\.obsidian\\.Obsidian)$, tag +notes"
        "match:class ^(spotify)$, tag +media"


        # ─────────────────────────────────────────────
        # Floating / dialogs
        # ─────────────────────────────────────────────

        "match:class ^(Rofi)$, float on"

        # Firefox Picture-in-Picture
        "match:title ^(Picture-in-Picture)$, float on"
        "match:title ^(Picture-in-Picture)$, pin on"
        "match:title ^(Picture-in-Picture)$, keep_aspect_ratio on"
        "match:title ^(Picture-in-Picture)$, move 72% 7%"
        "match:title ^(Picture-in-Picture)$, opacity 0.95 0.75"

        # Codium dialogs
        "match:class ^(codium)$, match:modal true, float on"
        "match:class ^(codium)$, match:modal true, center on"

        "match:initial_title ^(Add Folder to Workspace)$, float on"
        "match:initial_title ^(Add Folder to Workspace)$, size 70% 60%"

        "match:initial_title ^(Open Files)$, float on"
        "match:initial_title ^(Open Files)$, size 70% 60%"

        "match:initial_title ^(wants to save)$, float on"

        # ─────────────────────────────────────────────
        # Appearance
        # ─────────────────────────────────────────────

        "match:tag browser*, opacity 0.90 0.80"
        "match:tag projects*, opacity 0.90 0.80"
        "match:tag terminal*, opacity 0.80 0.70"
        "match:tag notes*, opacity 0.92 0.84"
        "match:tag media*, opacity 0.92 0.84"


        # ─────────────────────────────────────────────
        # Games
        # ─────────────────────────────────────────────

        "match:tag games*, no_blur on"
        "match:tag games*, fullscreen on"
      ];
    };
  };
}
