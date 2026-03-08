nix-shell -E '
  let
    pkgs = import <nixpkgs> {};
    wallhaven = import ./wallheaven-sync.nix {
      inherit pkgs;
      apiKey = "***REMOVED***";
      dest = "~/Nextcloud/ValesCloud/Wallpapers/";
      username = "Genei180";
    };
  in pkgs.mkShell {
    packages = [ wallhaven ];
  }
'
nix-shell -p tmsu jq coreutils

export WALLHAVEN_API_KEY=***REMOVED***
export WALLHAVEN_DEST=~/Nextcloud/ValesCloud/Wallpapers/
export WALLHAVEN_USER=Genei180
