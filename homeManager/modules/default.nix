{host, ...}: let
  # inherit (import ../../hosts/${host}/variables.nix) waybarChoice;
in {
  imports = [
    ./hyprland
    ./quickshell
    ./nextcloud.nix
    ./wally/wallhaven-sync.nix
    ./wally/wallpaper.nix
    ./rofi.nix
    ./screenshot.nix
  ];
}
