{
  description = "Nixos config flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Mobile NixOS tracks unstable separately from the other hosts.
    pocket-nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    mobile-nixos = {
      url = "github:mobile-nixos/mobile-nixos";
      flake = false;
    };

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
      url = "github:nvmd/nixos-raspberrypi/main";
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
      pocket = import ./hosts/pocket { inherit inputs; };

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
          ./hosts/ripper/configuration.nix
          inputs.home-manager.nixosModules.default
        ];
      };

      tvos = inputs.nixos-raspberrypi.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = { inherit inputs; };

        modules = [
          sops-nix.nixosModules.sops
          ./hosts/tvos/configuration.nix
          ./hosts/tvos/hardware-configuration.nix

          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "backup";
            home-manager.users.vale.imports = [
              ./homeManager/users/Vale/hosts/tvos.nix
            ];
          }
        ];
      };
    };
  };
}
