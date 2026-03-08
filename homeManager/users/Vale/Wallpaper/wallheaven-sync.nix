{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.wallhavenSync;

  script = pkgs.writeShellApplication {
    name = "wallheaven-sync";

    runtimeInputs = [
      pkgs.curl
      pkgs.jq
      pkgs.coreutils
      pkgs.tmsu
    ];

    text = ''
      WALLHAVEN_API_KEY="${cfg.apiKey}"
      export WALLHAVEN_API_KEY
      export WALLHAVEN_DEST="${cfg.dest}"
      export WALLHAVEN_USER="${cfg.username}"

      ${builtins.readFile ./wallheaven-sync.sh}
    '';
  };

in
{
  options.wallheavenSync = {
    enable = mkOption {
      type = types.bool;
      default = false;
      description = "Enable the wallhaven sync script.";
    };

    apiKey = mkOption {
      type = types.str;
      default = "";
      description = "Your Wallhaven API key.";
    };

    dest = mkOption {
      type = types.str;
      default = "$HOME/Wallpapers";
      description = "Destination folder for downloaded wallpapers.";
    };

    username = mkOption {
      type = types.str;
      default = "";
      description = "Wallhaven username for collections.";
    };
  };

  config = mkIf cfg.enable {
    home.packages = [ script ];
  };
}
