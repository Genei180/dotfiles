{
  description = "Nixos config flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    nixosConfigurations= { 
      default = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          ./hosts/default/configuration.nix
          inputs.home-manager.nixosModules.default
        ];
      };
      NixOs-Master = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
          ./hosts/cluster/rpi-master/configuration.nix
          inputs.home-manager.nixosModules.default
        ];
      };
      NixOs-Node1 = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
	  ./hosts/cluster/rpi-node-01/configuration.nix
	  inputs.home-manager.nixosModules.default
	];
      };
      chongus = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [
	  ./hosts/cluster/chongus/configuration.nix
          inputs.home-manager.nixosModules.default
        ];
      };
    };
  };
}
