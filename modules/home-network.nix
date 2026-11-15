{ lib, ... }:
{
  options.home.network = lib.mkOption {
    type = lib.types.str;
    default = "DrogenfandungsUberwachungsvan#42";
    description = "SSID of the trusted home Wi-Fi network.";
  };

  config = {
    networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
    networking.defaultGateway = "192.168.0.1";

    nix.settings.experimental-features = [ "nix-command" "flakes" ];
  };
}
