
# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      # inputs.home-manager.nixosModules.default
    ];

  # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
  boot.loader.grub.enable = false;
  # Enables the generation of /boot/extlinux/extlinux.conf
  boot.loader.generic-extlinux-compatible.enable = true;

  # Network config
  networking.hostName = "NixOs-Master"; # Define your hostname.
  networking.interfaces.eth0.ipv4.addresses = [ {
    address = "192.168.0.180";
    prefixLength = 24;
  } ];
  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
  networking.defaultGateway = "192.168.0.1";
 
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # networking.firewall.allowedTCPPorts = [
  #  6443
  #];
  # networking.firewall.allowedUDPPorts = [
  #   8472 # k3s, flannel: required if usning multi-node for inter-node networking
  # ];

  services.k3s.enable = true;
  services.k3s.role = "server";
  services.k3s.extraFlags = toString [
    # "--kubelet-arg=v=4" # Optionally add additional args to k3s
  ];

  programs.git = {
    enable = true;
    userName  = "Genei180";
    userEmail = "valentin.springer99@gmail.com";
     aliases = {
      gc = "commit";
      co = "checkout";
      s = "status";
    };
  };


  # Set your time zone.
  time.timeZone = "Europe/Amsterdam";

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.root = {
    isSystemUser = true;
    isNormalUser = false;
    shell = pkgs.bash;
    home = lib.mkDefault "/home/root";
    hashedPassword = "$y$j9T$9L5UcIc5M9nKB8KDPFOTa.$KtaN5eqBjRC7j.ZF96Z.yoAjEAj/JptB4GE0MtMORJB";
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
    openssh.authorizedKeys.keys = [ "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDLHZIxccz43Y0DuLgwk4ztcpUt+tM8onkEd9y1iXZEfDIRR+twpuf5t1PmhPbHQkZYmIu5yYbHhW6u2wnfsS6c7MekxiDGZKk63EZ7i3DtehuriY2ZlBnsvpnYxoThLSed816bTe9zlux5xOB4Y2IGMU633SUWJbMyjntz7oUcB3Ed7D9iTxsj1553A92PdNfQrWTIrOxgR7qc1iTAxe8r2pjvKL0nmb5CjzRIWWDuxKGXqd6u2YFCAnx4Xgz7wgpP/lx3lQB/43xHRZ44Ig42zanVngc1J825KHs7+FI4/SFzEKranLJ1qzNRlS6ZD6jF6e02P/csqNOrzvt/HKwX7/MY4BLUsZOJ/nYV3gApiA0MQF8NsgALIr4dG0blRYNwenZo6xo7M/aulEDqR+Jqg0SA6is/SW7w//2Aq9eCj8aC3TXYAb4AMX8O8W8wYAmrSny6z/G8bzjsjQCNxgqhTk4Ar3meQKMnzFzlNq9fh2FMG4FNkKDmeIYbD9aCMTk= Drop Tec@Vales-Desktop" ];
  };

  users.users.genei180 = {
    isNormalUser = true;
    home = "/home/genei180";
    hashedPassword = "$y$j9T$9L5UcIc5M9nKB8KDPFOTa.$KtaN5eqBjRC7j.ZF96Z.yoAjEAj/JptB4GE0MtMORJB";
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
    openssh.authorizedKeys.keys = [ "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDLHZIxccz43Y0DuLgwk4ztcpUt+tM8onkEd9y1iXZEfDIRR+twpuf5t1PmhPbHQkZYmIu5yYbHhW6u2wnfsS6c7MekxiDGZKk63EZ7i3DtehuriY2ZlBnsvpnYxoThLSed816bTe9zlux5xOB4Y2IGMU633SUWJbMyjntz7oUcB3Ed7D9iTxsj1553A92PdNfQrWTIrOxgR7qc1iTAxe8r2pjvKL0nmb5CjzRIWWDuxKGXqd6u2YFCAnx4Xgz7wgpP/lx3lQB/43xHRZ44Ig42zanVngc1J825KHs7+FI4/SFzEKranLJ1qzNRlS6ZD6jF6e02P/csqNOrzvt/HKwX7/MY4BLUsZOJ/nYV3gApiA0MQF8NsgALIr4dG0blRYNwenZo6xo7M/aulEDqR+Jqg0SA6is/SW7w//2Aq9eCj8aC3TXYAb4AMX8O8W8wYAmrSny6z/G8bzjsjQCNxgqhTk4Ar3meQKMnzFzlNq9fh2FMG4FNkKDmeIYbD9aCMTk= Drop Tec@Vales-Desktop" ];
  };

  # Enable common container config files in /etc/containers
  #virtualisation.podman.enable = true
  virtualisation = {
    podman = {
      enable = true;
      # Create a `docker` alias for podman, to use it as a drop-in replacement
      dockerCompat = true;
      # Required for containers under podman-compose to be able to talk to each other.
      defaultNetwork.settings.dns_enabled = true;      
    };
  };

  # Enable container name DNS for non-default Podman networks.
  # https://github.com/NixOS/nixpkgs/issues/226365
  # networking.firewall.interfaces."podman+".allowedUDPPorts = [ 53 25565 ];  


  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    podman
    podman-compose
    mdadm
  ];

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
    settings.PasswordAuthentication = false;
  };

  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [ 53 ];
  networking.firewall.allowedUDPPorts = [ 53 ];
  # Or disable the firewall altogether.
  #networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "24.05"; # Did you read the comment?
}

