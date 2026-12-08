{
  nixos-raspberrypi,
  lib,
  pkgs,
  ...
}:

{
  imports = [ ./raspberrypi.nix ];

  boot.loader.raspberry-pi = {
    variant = "5";
    bootloader = lib.mkDefault "kernelboot";
    firmwarePackage =
      lib.mkDefault
        nixos-raspberrypi.packages.${pkgs.stdenv.hostPlatform.system}.raspberrypifw;
  };

  boot.kernelPackages =
    lib.mkDefault
      nixos-raspberrypi.packages.${pkgs.stdenv.hostPlatform.system}.linuxPackages_rpi5;
  # NixOS 26.11's default reads kernel.buildDTBs, which was not exposed by
  # this known-good 26.05 vendor kernel package even though it builds DTBs.
  hardware.deviceTree.enable = true;
  boot.initrd.availableKernelModules = [
    "nvme" # nvme drive connected with pcie
  ];
}
