# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ pkgs, lib, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/locales.nix
    ../../modules/home-network.nix
  ];

  networking.hostName = "Brain";
  networking.interfaces.eth0.ipv4.addresses = [
    {
      address = "192.168.0.40";
      prefixLength = 24;
    }
  ];

  # SSH keys are managed on the host while the SOPS module is not in use.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  hardware.nvidia-jetpack.enable = true;
  hardware.nvidia-jetpack.som = "orin-nano";
  hardware.nvidia-jetpack.carrierBoard = "devkit";
  hardware.nvidia-jetpack.super = true;

  # GCC 16 can ICE in sched_fusion when compiling the T234 HWPM module.
  # Limit the workaround to JetPack's out-of-tree kernel modules.
  hardware.nvidia-jetpack.kernelPackagesExtension = lib.mkAfter (final: prev: {
    nvidia-oot-modules = prev.nvidia-oot-modules.overrideAttrs (old: {
      makeFlags = old.makeFlags ++ [ "KCFLAGS=-fno-schedule-fusion" ];
    });
  });

  # NVIDIA changed the mutable nvdisplay GitLab content without moving its
  # revision. Their R36.5.2 BSP URL also intermittently returns a corrupt CDN
  # response, so fetch the officially checksummed archive through a separate
  # cache key. Fixed-output integrity checking remains enabled for both.
  nixpkgs.overlays = [
    (final: prev: {
      nvidia-jetpack6 = prev.nvidia-jetpack6.overrideScope (_: jetpackPrev: {
        kernel = let
          original = jetpackPrev.kernel;
          seedPatch = builtins.toFile "randstruct-provide-seed-5.15.patch" ''
            diff --git a/scripts/gcc-plugins/gen-random-seed.sh b/scripts/gcc-plugins/gen-random-seed.sh
            --- a/scripts/gcc-plugins/gen-random-seed.sh
            +++ b/scripts/gcc-plugins/gen-random-seed.sh
            @@ -4,2 +4,2 @@
             if [ ! -f "$1" ]; then
            -	SEED=`od -A n -t x8 -N 32 /dev/urandom | tr -d ' \n'`
            +	SEED="NIXOS_RANDSTRUCT_SEED"
          '';
          replaceSeedPatch = patches: map
            (patch: if pkgs.lib.hasSuffix "randstruct-provide-seed-5.19.patch" (toString patch)
              then seedPatch else patch)
            patches;
          bpfTypesPatch = builtins.toFile "tools-add-128-bit-integer-types-for-aarch64.patch" ''
            --- a/tools/include/linux/types.h
            +++ b/tools/include/linux/types.h
            @@ -24,1 +24,6 @@
             } gfp_t;
            +#ifdef __SIZEOF_INT128__
            +typedef __signed__ __int128 __s128 __attribute__((aligned(16)));
            +typedef unsigned __int128 __u128 __attribute__((aligned(16)));
            +#endif
            +
          '';
          fixPatches = patches:
            let replaced = replaceSeedPatch patches;
            in replaced ++ pkgs.lib.optional
              (!(builtins.any (patch: pkgs.lib.hasSuffix "tools-add-128-bit-integer-types-for-aarch64.patch" (toString patch)) replaced))
              bpfTypesPatch;
          configfile = original.configfile.overrideAttrs (old: {
            patches = fixPatches old.patches;
          });
          moduleBuildDependencies = map
            (dependency: if (dependency.pname or "") == "setup-module-compression"
              then dependency.overrideAttrs (_: { inherit configfile; })
              else dependency)
            original.moduleBuildDependencies;
        in original.overrideAttrs (old: {
          patches = fixPatches old.patches;
          configurePhase = builtins.appendContext
            (builtins.replaceStrings [ (toString original.configfile) ] [ (toString configfile) ] (builtins.unsafeDiscardStringContext old.configurePhase))
            (builtins.removeAttrs (builtins.getContext old.configurePhase) [ (builtins.unsafeDiscardStringContext original.configfile.drvPath) ]);
          passthru = old.passthru // { inherit configfile moduleBuildDependencies; };
        });

        gitRepos = jetpackPrev.gitRepos // {
          nvdisplay = final.fetchgit {
            url = "https://gitlab.com/nvidia/nv-tegra/tegra/kernel-src/nv-kernel-display-driver.git";
            rev = "8e7950e96fc392bedfb3645b39e0598bd5dae232";
            hash = "sha256-7t6mh/8MGVyqgDB6jO7NznZF+N2hrUYMpujRA+sbVMQ=";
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

  networking.firewall.allowedTCPPorts = [
    22 # SSH
    10200 # Piper
  ];

  # Preserve the release used when this machine was first installed.
  system.stateVersion = "25.11";
}
