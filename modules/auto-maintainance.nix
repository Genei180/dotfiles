{ config, lib, pkgs, inputs, ... }:
{
  # Auto Update System
  # system.autoUpgrade.allowReboot = true;
  system.autoUpgrade = {
    enable = true;
    flake = inputs.self.outPath;
    flags = [
      "--update-input"
      "nixpkgs"
      "--no-write-lock-file"
      "-L" # print build logs
    ];
    dates = "02:00";
    randomizedDelaySec = "45min";
  };

  # Clean System
  nix.gc.automatic = true;
  nix.gc.dates = "02:00";
  nix.gc.options = "--delete-older-than 7d";
}
