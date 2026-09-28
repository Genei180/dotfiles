
# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./../../modules/sops.nix
      ./../../modules/default-users.nix
      ./../../modules/ssh-access.nix
      # inputs.home-manager.nixosModules.default
    ];

  # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
  boot.loader.grub.enable = false;
  # Enables the generation of /boot/extlinux/extlinux.conf
  boot.loader.generic-extlinux-compatible.enable = true;

  # Network config
  networking.hostName = "NixOs-Node1"; # Define your hostname.
  networking.interfaces.eth0.ipv4.addresses = [ {
    address = "192.168.0.181";
    prefixLength = 24;
  } ];
  networking.nameservers = [ "1.1.1.1" "8.8.8.8" ];
  networking.defaultGateway = "192.168.0.1";
 
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  networking.firewall.allowedTCPPorts = [
    53
    8321 # Home Assistant
    #6443 # k3s Api Server
    #10250 # kubelet Metrics
  ];
  networking.firewall.allowedUDPPorts = [
    53
    8472 # k3s, flannel: required if usning multi-node for inter-node networking
  ];

  programs.git = {
    enable = true;
  };


  # Set your time zone.
  time.timeZone = "Europe/Berlin";
  services.dbus.enable = true;
  #services.bluez.enable = true;
  hardware.bluetooth.enable = true;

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
    gnumake
    wget
    podman
    podman-compose
    mdadm
    #k3s
  ];

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
    settings.PasswordAuthentication = false;
  };

  systemd.services.master-backup-sync = {
    description = "Mirror NixOs-Master data disk to the local backup disk";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    unitConfig.RequiresMountsFor = [ "/mnt/disk_backup" ];
    path = [ pkgs.openssh pkgs.rsync ];

    serviceConfig = {
      Type = "oneshot";
    };

    script = ''
      rsync \
        --archive \
        --hard-links \
        --acls \
        --xattrs \
        --numeric-ids \
        --delete-delay \
        --partial \
        --human-readable \
        --info=stats2 \
        --protect-args \
        -e 'ssh -i /root/.ssh/nixos_id_rsa -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=yes' \
      root@192.168.0.180:/mnt/disk/ \
      /mnt/disk_backup/
    '';
  };

  systemd.timers.master-backup-sync = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Sun *-*-* 03:30:00";
      Persistent = true;
      RandomizedDelaySec = "15m";
    };
  };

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
