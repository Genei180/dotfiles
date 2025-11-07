# Path to your flake, usually the system config dir
FLAKE ?= .

# Set hostname explicitly if needed (optional, helpful for multiple systems)
HOSTNAME := $(shell hostname)

.PHONY: switch boot update clean status

## Apply system configuration immediately
switch:
	sudo nixos-rebuild switch --flake $(FLAKE)#$(HOSTNAME)

## Rebuild and activate on next boot
boot:
	sudo nixos-rebuild boot --flake $(FLAKE)#$(HOSTNAME)

## Update flake inputs and switch system
update:
	nix flake update --flake $(FLAKE)
	make switch

## Remove old generations and garbage
clean:
	sudo nix-collect-garbage --delete-older-than 3d
	sudo nix store optimise

## Show current system and flake input versions
status:
	nixos-rebuild list-generations
	nix flake metadata $(FLAKE)

