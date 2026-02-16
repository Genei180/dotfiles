{ config, pkgs, ... }:

let
  cursorThemeName = "Future-Cyan-Hyprcursor_Theme";
  cursorSize = 40;

  # Fetch the cursor theme from GitLab
  cursorThemePackage = pkgs.stdenv.mkDerivation {
    name = "hyprcursor-${cursorThemeName}";
    src = pkgs.fetchFromGitLab {
      owner   = "Pummelfisch";
      repo = "future-cyan-hyprcursor";
      rev     = "main";
      sha256  = "1237r7yjxjwpk1ln7lasq908zswld2qbvg857x64kla7clzxvckb";
    };
    installPhase = ''
      mkdir -p $out/share/icons/
      # Copy Themes to Icon Folder
      cp -r $src/. $out/share/icons/
    '';
  };
in
{

  # Use the dedicated home.pointerCursor option
  home.pointerCursor = {
    enable = true;
    name = cursorThemeName;
    size = cursorSize;
    package = cursorThemePackage;

    # Enable backend-specific settings
    gtk.enable = true;
    x11.enable = true;
  };

  # Hyprland-specific settings
  wayland.windowManager.hyprland.settings = {
    env = [
      "HYPRCURSOR_THEME,${cursorThemeName}"
      "HYPRCURSOR_SIZE,${toString cursorSize}"
    ];

    exec-once = [
      "gsettings set org.gnome.desktop.interface cursor-theme '${cursorThemeName}'"
      "gsettings set org.gnome.desktop.interface cursor-size 24"
    ];
  };
}
