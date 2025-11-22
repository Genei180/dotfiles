{ config, lib, pkgs, ... }:
{
  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
  networking.defaultGateway = "192.168.0.1";

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}