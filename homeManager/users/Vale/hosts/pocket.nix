{ ... }:

{
  imports = [
    ../modules/shell.nix
    ../../../modules/nextcloud.nix
  ];

  xdg.configFile."alacritty/alacritty.toml".text = ''
    [window]
    opacity = 0.85
  '';
}