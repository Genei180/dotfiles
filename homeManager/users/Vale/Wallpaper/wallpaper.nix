{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.set_wallpaper;

  script = pkgs.writeShellApplication {
      name = "set_wallpaper";

      runtimeInputs = [
        pkgs.tmsu
        pkgs.coreutils
        pkgs.wallust
      ];

      text = ''
        export WALLPAPER_DIR="${cfg.wallpaperDir}"
        export ALLOWED_TAGS="${cfg.allowedTags}"

        ${builtins.readFile ./set_random_wallpaper.sh}
      '';
    };
in
{
  options.set_wallpaper = {
    enable = mkOption {
      type = types.bool;
      default = false;
      description = "Enable the wallhaven sync script.";
    };

    wallpaperDir = mkOption {
      type = types.path;
      default = "${config.home.homeDirectory}/Nextcloud/ValesCloud/Wallpapers";
      description = "Directory containing wallpapers.";
    };

    allowedTags = mkOption {
      type = types.str;
      default = "sfw";
      description = "Comma-separated TMSU tags for selecting wallpapers.";
    };
  };

  config = mkIf cfg.enable {
    home.packages = [
      script
    ];
  };
}
