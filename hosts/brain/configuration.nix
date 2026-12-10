# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/sops.nix
    ../../modules/locales.nix
    ../../modules/home-network.nix
    ../../modules/default-users.nix
    ../../modules/ssh-access.nix
  ];

  networking.hostName = "Brain";
  networking.interfaces.eth0.ipv4.addresses = [
    {
      address = "192.168.0.40";
      prefixLength = 24;
    }
  ];

  hardware.nvidia-jetpack.enable = true;
  hardware.nvidia-jetpack.som = "orin-nano";
  hardware.nvidia-jetpack.carrierBoard = "devkit";
  hardware.nvidia-jetpack.super = true;

  # NVIDIA changed the mutable nvdisplay GitLab content without moving its
  # revision. Their R36.5.2 BSP URL also intermittently returns a corrupt CDN
  # response, so fetch the officially checksummed archive through a separate
  # cache key. Fixed-output integrity checking remains enabled for both.
  nixpkgs.overlays = [
    (final: prev: {
      nvidia-jetpack6 = prev.nvidia-jetpack6.overrideScope (_: jetpackPrev: {
        gitRepos = jetpackPrev.gitRepos // {
          nvdisplay = final.fetchgit {
            url = "https://gitlab.com/nvidia/nv-tegra/tegra/kernel-src/nv-kernel-display-driver.git";
            rev = "8e7950e96fc392bedfb3645b39e0598bd5dae232";
            hash = "sha256-oHUnx4bDyTFb4pI90Psv/KdTxXf/enzCsQEZBw/jxic=";
          };
        };

        # Keep JetPack's existing BSP patches/postPatch (including the Orin
        # PCIe overlay), replacing only the archive URL cache key. The hash is
        # NVIDIA's official R36.5.2 archive hash, verified against its release
        # SHA-1 manifest and with bzip2's integrity test.
        bspSrc = jetpackPrev.bspSrc.overrideAttrs (_: {
          src = final.runCommand "l4t-unpacked" {
            src = final.fetchurl {
              url = "https://developer.download.nvidia.com/embedded/L4T/r36_Release_v5.2/releases/Jetson_Linux_R36.5.2_aarch64.tbz2?jetpack-nixos-cache-bypass=1";
              hash = "sha256-dSMmJkxeFoJtMESnjlmuBhCUZ9N3BRQ7lOZkyRpHH0c=";
            };
            nativeBuildInputs = [ final.buildPackages.bzip2 ];
          } ''
            bzip2 -d -c $src | tar xf -
            mv Linux_for_Tegra $out
          '';
        });
      });
    })
  ];

  environment.systemPackages = with pkgs; [
    docker
    docker-compose
  ];

  hardware.nvidia-container-toolkit.enable = true;
  hardware.graphics.enable = true;

  virtualisation.docker.enable = true;
  # Ollama runs in a Jetson CUDA container through the NVIDIA Container Toolkit.  # Keep Docker enabled here; the obsolete Docker enableNvidia option is not used.

  # Jetson Docker image extraction can fail with "archive/tar: invalid tar
  # header" unless pigz is disabled in the daemon environment.
  systemd.services.docker.environment.MOBY_DISABLE_PIGZ = "1";

  networking.firewall.allowedTCPPorts = [ 10200 ]; # Piper

  # Preserve the release used when this machine was first installed.
  system.stateVersion = "25.11";
}
