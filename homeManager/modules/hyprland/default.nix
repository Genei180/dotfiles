{host, ...}: let
  # inherit (import ../../../hosts/${host}/variables.nix) animChoice;
in {
  imports = [
    ./animations-def.nix
    ./binds.nix
    ./env.nix
    ./hypridle.nix
    ./workspaces.nix
    ./hyprland.nix
    ./hyprlock.nix
    ./windowrules.nix
    ./monitor.nix
    ./hyprcursor-theme.nix
    ./hyprsunset.nix
  ];
}
