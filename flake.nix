{
  description = "Nixos config flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";

      # THIS IS IMPORTANT
      # Mismatched system dependencies will lead to crashes and other issues.
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-raspberrypi = {
      # Upstream's NixOS 26.11 compatibility branch. Keep this explicit until
      # https://github.com/nvmd/nixos-raspberrypi/pull/305 lands on main.
      url = "github:paolobarbolini/nixos-raspberrypi/nixos-26.11-upgrade";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Kernel-only compatibility source. Keep TVOS userspace on 26.11 while
    # selecting the matching Raspberry Pi vendor kernel/firmware bundle from
    # this 26.05-compatible source. This pin supplies 6.18.64 and its
    # post-6.18.59 rpi-hevc-dec fixes without changing TVOS userspace.
    nixos-raspberrypi-kernel.url =
      "github:nvmd/nixos-raspberrypi/82f80ecc62a8ada7b1e4b3f9f9de38e79b2b9523";

    nixos-aarch64-widevine = {
      url = "github:epetousis/nixos-aarch64-widevine";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # For Jetson
    jetpack.url = "github:anduril/jetpack-nixos/master"; # Add this line
    jetpack.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { 
    self, 
    nixpkgs, 
    jetpack, 
    sops-nix,
    ... 
  }@inputs: {
    nixosConfigurations= { 
      mvp = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          ./hosts/mvp/configuration.nix
          inputs.home-manager.nixosModules.mvp
        ];
      };

      top = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          sops-nix.nixosModules.sops
          ./hosts/top/configuration.nix
          # make home-manager as a module of nixos
          # so that home-manager configuration will be deployed automatically when executing `nixos-rebuild switch`
          inputs.home-manager.nixosModules.home-manager
          {
            # Optionally, use home-manager.extraSpecialArgs to pass arguments to home.nix
            home-manager.extraSpecialArgs = {
              inherit inputs;
            };

            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
  
            home-manager.users.vale = import ./homeManager/users/Vale/home.nix;
            home-manager.backupFileExtension = "backup";
          }
        ];
      };

      dev = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          sops-nix.nixosModules.sops
          ./hosts/dev/configuration.nix
          # make home-manager as a module of nixos
          # so that home-manager configuration will be deployed automatically when executing `nixos-rebuild switch`
          inputs.home-manager.nixosModules.home-manager
          {
            # Optionally, use home-manager.extraSpecialArgs to pass arguments to home.nix
            home-manager.extraSpecialArgs = {
              inherit inputs;
            };
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
  
            home-manager.users.vale = import ./homeManager/users/Vale/home.nix;
            home-manager.backupFileExtension = "backup";

          }
        ];
      };

      NixOs-Master = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          sops-nix.nixosModules.sops
          ./hosts/NixOs-Master/configuration.nix
          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.extraSpecialArgs = {
              inherit inputs;
            };
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.vale = import ./homeManager/users/Vale/home.nix;
            home-manager.backupFileExtension = "backup";
          }
        ];
      };

      NixOs-Node1 = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          sops-nix.nixosModules.sops
          ./hosts/NixOs-Node1/configuration.nix
          inputs.home-manager.nixosModules.default
        ];
      };

      chongus = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          sops-nix.nixosModules.sops
          ./hosts/chongus/configuration.nix
          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.extraSpecialArgs = {
              inherit inputs;
            };
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.vale = import ./homeManager/users/Vale/home.nix;
            home-manager.backupFileExtension = "backup";
          }
        ];
      };

      Brain = nixpkgs.lib.nixosSystem {
        modules = [
          sops-nix.nixosModules.sops
	        sops-nix.nixosModules.sops
          ./hosts/brain/configuration.nix 
          jetpack.nixosModules.default
        ];
      };
      
      ripper = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          sops-nix.nixosModules.sops
          ./hosts/ripper/configuration.nix
          inputs.home-manager.nixosModules.default
        ];
      };

      tvos = inputs.nixos-raspberrypi.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = { inherit inputs; };

        modules = [
          ({ ... }:
            let
              legacyRpiSystem = inputs.nixos-raspberrypi-kernel.lib.nixosSystem {
                system = "aarch64-linux";
                modules = [
                  inputs.nixos-raspberrypi-kernel.nixosModules.raspberry-pi-5.base
                ];
              };
            in
            {
              boot.kernelPackages = legacyRpiSystem.config.boot.kernelPackages;
            }
          )
          sops-nix.nixosModules.sops
          ./hosts/tvos/configuration.nix
          ./hosts/tvos/hardware-configuration.nix

          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Avoid colliding with VacuumTube's pre-existing .backup file when
            # Home Manager replaces its declarative configuration on TVOS.
            home-manager.backupFileExtension = "hm-backup";
            # TVOS keeps its own Home Manager state version, so import only
            # the TVOS profile rather than Vale's shared Home Manager entry
            # point. Its pairing recovery snapshot is decrypted by the NixOS
            # Sops module as root, because the user service cannot read the
            # root-only age key under /etc/ssh.
            home-manager.users.vale = {
              imports = [
                ./homeManager/users/Vale/hosts/tvos.nix
              ];
            };
          }
        ];
      };
    };
  };
}
