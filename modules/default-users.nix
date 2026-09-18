{ config, lib, pkgs, ... }:
{
  sops.secrets.authorized_keys = {
    sopsFile = ../secrets/ssh.yaml;
    mode = "0400";
  };
  sops.secrets.root_password_hash.sopsFile = ../secrets/users.yaml;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.root = {
    isSystemUser = true;
    isNormalUser = false;
    shell = pkgs.bash;
    home = lib.mkDefault "/home/root";
    initialPassword = "0815";
    hashedPasswordFile = config.sops.secrets.root_password_hash.path;
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
  };

  users.users.vale = {
    isNormalUser = true;
    description = "Vale";
    initialPassword = "0815";
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
  };

  systemd.services.sops-authorized-keys = {
    description = "Install SOPS-managed SSH authorized keys";
    after = [ "sops-nix.service" ];
    before = [ "sshd.service" ];
    requiredBy = [ "sshd.service" ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    script = ''
      install -d -m 0700 ${config.users.users.root.home}/.ssh /home/vale/.ssh
      install -m 0600 ${config.sops.secrets.authorized_keys.path} ${config.users.users.root.home}/.ssh/authorized_keys
      install -m 0600 ${config.sops.secrets.authorized_keys.path} /home/vale/.ssh/authorized_keys
      chown -R root:root ${config.users.users.root.home}/.ssh
      chown -R vale:users /home/vale/.ssh
    '';
  };

}
