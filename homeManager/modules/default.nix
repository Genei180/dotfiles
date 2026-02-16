{host, ...}: let
  # inherit (import ../../hosts/${host}/variables.nix) waybarChoice;
in {
  imports = [
    # ./bash.nix
    # ./bashrc-personal.nix
    # ./git.nix       ?
    ./hyprland
    # ./lazygit.nix
    # ./rofi          ?
    # ./starship.nix  ?
      ./quickshell
      ./nextcloud.nix
    # ./wlogout
    # ./yazi           ?
  ];
}
