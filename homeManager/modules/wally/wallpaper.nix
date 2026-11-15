{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.set_wallpaper;

  script = pkgs.writeShellApplication {
      name = "set_wallpaper";

      runtimeInputs = with pkgs; [
        tmsu
        coreutils
        wallust
        imagemagick
        jq
        networkmanager
      ];

      text = ''
        export WALLPAPER_DIR="${cfg.wallpaperDir}"
        export ALLOWED_TAGS="${cfg.allowedTags}"
        export NSFW_TAGS="${cfg.nsfwTags}"
        export SAFE_WIFI_SSIDS_JSON=${escapeShellArg (builtins.toJSON cfg.safeWifiSsids)}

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
      default = "${config.home.homeDirectory}/Wallpapers";
      description = "Directory containing wallpapers.";
    };

    allowedTags = mkOption {
      type = types.str;
      default = "sfw";
      description = "Base TMSU query for selecting wallpapers.";
    };

    nsfwTags = mkOption {
      type = types.str;
      default = "nsfw";
      description = "TMSU query added to the wallpaper selection only on a safe Wi-Fi network.";
    };

    safeWifiSsids = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "My trusted home Wi-Fi" ];
      description = ''
        Wi-Fi SSIDs on which wallpapers matching nsfwTags may be selected.
        NetworkManager is queried at wallpaper-selection time. An empty list,
        a disconnected system, Ethernet, or an unknown SSID never enables NSFW
        wallpapers.
      '';
    };
  };

  config = mkIf cfg.enable {
    home.packages = [
      script
    ];
  };
}
